import os
import uuid
from time import time, sleep
from PIL import Image
import argparse

import ops

FILE_NAME_INDEX = 1
OUTPUT_DIRECTORY = ops.TMP  # Use the same TMP path as in ops.py


def ensure_output_directory():
    """Ensure the output directory exists."""
    if not os.path.exists(OUTPUT_DIRECTORY):
        os.makedirs(OUTPUT_DIRECTORY)


def image_processing(file_name, image_path):
    path_list = []
    start = time()
    with Image.open(image_path) as image:
        tmp = image
        path_list += ops.flip(image, file_name)
        path_list += ops.rotate(image, file_name)
        path_list += ops.filter(image, file_name)
        path_list += ops.gray_scale(image, file_name)
        path_list += ops.resize(image, file_name)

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

    ensure_output_directory()

    # Process the image
    start = time()
    image_processing_latency, path_list = image_processing(os.path.basename(input_path), input_path)
    latencies["function_execution"] = image_processing_latency # measured in seconds
    # print("PATH_LIST OUTSIDE", path_list)

    timestamps["finishing_time"] = time()

    # latency = time() - start, is in seconds
    return {"latencies": latencies, "timestamps": timestamps, "metadata": metadata, "output_files": path_list}

def run_for_duration(event, duration=None, save_results=False):
    if duration:
        end_time = time() + duration
        while time() < end_time:
            result = main(event)
            # append results to a log file if save-results is set to true
            if save_results:
                with open("test.log", 'a') as f:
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
    parser.add_argument('--save-results', type=int, help="Save results to a log file", required=False)

    # Parse the arguments
    args = parser.parse_args()

    event = {
        "input_path": "image.jpg",
        "metadata": {"description": "Example image processing task"}
    }

    # Pass the duration parameter from user input
    run_for_duration(event, args.duration, args.save_results)