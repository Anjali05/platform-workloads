import os
import uuid
from time import time, sleep
from PIL import Image
import argparse
from PIL import Image, ImageFilter



FILE_NAME_INDEX = 1

def flip(image, file_name, TMP):
    path_list = []
    path = TMP + "flip-left-right-" + file_name
    img = image.transpose(Image.FLIP_LEFT_RIGHT)
    img.save(path)
    path_list.append(path)

    path = TMP + "flip-top-bottom-" + file_name
    img = image.transpose(Image.FLIP_TOP_BOTTOM)
    img.save(path)
    path_list.append(path)

    return path_list


def rotate(image, file_name, TMP):
    path_list = []
    path = TMP + "rotate-90-" + file_name
    img = image.transpose(Image.ROTATE_90)
    img.save(path)
    path_list.append(path)

    path = TMP + "rotate-180-" + file_name
    img = image.transpose(Image.ROTATE_180)
    img.save(path)
    path_list.append(path)

    path = TMP + "rotate-270-" + file_name
    img = image.transpose(Image.ROTATE_270)
    img.save(path)
    path_list.append(path)

    return path_list


def filter(image, file_name, TMP):
    path_list = []
    path = TMP + "blur-" + file_name
    img = image.filter(ImageFilter.BLUR)
    img.save(path)
    path_list.append(path)

    path = TMP + "contour-" + file_name
    img = image.filter(ImageFilter.CONTOUR)
    img.save(path)
    path_list.append(path)

    path = TMP + "sharpen-" + file_name
    img = image.filter(ImageFilter.SHARPEN)
    img.save(path)
    path_list.append(path)

    return path_list


def gray_scale(image, file_name, TMP):
    path = TMP + "gray-scale-" + file_name
    img = image.convert('L')
    img.save(path)
    return [path]


def resize(image, file_name, TMP):
    path = TMP + "resized-" + file_name
    image.thumbnail((128, 128))
    image.save(path)
    return [path]

def ensure_output_directory(OUTPUT_DIRECTORY):
    """Ensure the output directory exists."""
    if not os.path.exists(OUTPUT_DIRECTORY):
        os.makedirs(OUTPUT_DIRECTORY)


def image_processing(file_name, image_path, output_path):
    path_list = []
    start = time()
    with Image.open(image_path) as image:
        tmp = image
        path_list += flip(image, file_name, output_path)
        path_list += rotate(image, file_name, output_path)
        path_list += filter(image, file_name, output_path)
        path_list += gray_scale(image, file_name, output_path)
        path_list += resize(image, file_name, output_path)

    latency = time() - start
    # print("PATH_LIST", path_list)
    return latency, path_list


def main(event):
    """Main function to process the image locally."""
    latencies = {}
    timestamps = {}
    timestamps["starting_time"] = time()

    # Extract local file paths and metadata
    input_path = event['input_path']  # Local input image path
    metadata = event['metadata']

    ensure_output_directory(event['output_path'])

    # Process the image
    start = time()
    image_processing_latency, path_list = image_processing(os.path.basename(input_path), input_path, event['output_path'])   
    latencies["function_execution"] = image_processing_latency
    # print("PATH_LIST OUTSIDE", path_list)

    timestamps["finishing_time"] = time()

    # latency = time() - start, is in seconds
    return {"latencies": latencies, "timestamps": timestamps, "metadata": metadata, "output_files": path_list}

def run_for_duration(event, duration=None, output_path=None,save_results=False):
    if duration:
        end_time = time() + duration
        while time() < end_time:
            result = main(event)
            # append results to a log file if save-results is set to true
            if save_results:
                with open(str(output_path) + "/test.log", 'a') as f:
                    f.write(str(result) + '\n')
            # sleep(1)  # Optional: sleep interval to prevent maxing out CPU
    else:
        result = main(event)
        # print(result)

# if __name__ == "__main__":
#     event = {
#         "input_path": "image.jpg",
#         "metadata": {"description": "Example image processing task"}
#     }
#     result = main(event)
#     print(result)

if __name__ == "__main__":
    # Set up argparse to take duration as a command-line argument
    parser = argparse.ArgumentParser(description="Run image processing task for a specified duration.")
    parser.add_argument('--duration', type=int, help="Duration to run the task in seconds. Set to 0 for one iteration.")

    # add output file path and image path
    parser.add_argument('--out-path', type=str, help="Path to image.jpg and test.log", required=True)
    parser.add_argument('--save-results', type=int, help="Save results to a log file", required=False)



    # Parse the arguments
    args = parser.parse_args()

    event = {
        "input_path": str(args.out_path) + "/image.jpg",
        "output_path": str(args.out_path) + "/",
        "metadata": {"description": "Example image processing task"}
    }

    # Pass the duration parameter from user input
    run_for_duration(event, args.duration, args.out_path, args.save_results)