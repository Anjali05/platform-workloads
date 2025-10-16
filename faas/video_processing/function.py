import uuid
from time import time
import cv2
import argparse


# Temporary directory
TMP_DIR = "/tmp/"
FILE_NAME_INDEX = 0
FILE_PATH_INDEX = 2

def video_processing(object_key, video_path):
    """
    Processes the video by converting frames to grayscale.

    Args:
        object_key (str): Identifier for the video (e.g., file name).
        video_path (str): Path to the input video file.

    Returns:
        tuple: Latency of processing and the path to the output video file.
    """
    file_name = object_key.split(".")[FILE_NAME_INDEX]
    result_file_path = TMP_DIR + file_name + '-output.avi'

    video = cv2.VideoCapture(video_path)

    width = int(video.get(3))
    height = int(video.get(4))

    fourcc = cv2.VideoWriter_fourcc(*'XVID')
    out = cv2.VideoWriter(result_file_path, fourcc, 20.0, (width, height))

    start = time()
    while video.isOpened():
        ret, frame = video.read()

        if ret:
            gray_frame = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
            tmp_file_path = TMP_DIR + 'tmp.jpg'
            cv2.imwrite(tmp_file_path, gray_frame)
            gray_frame = cv2.imread(tmp_file_path)
            out.write(gray_frame)
        else:
            break

    latency = time() - start

    video.release()
    out.release()
    return latency, result_file_path

def main(event):
    """
    Main function to process the video locally.

    Args:
        event (dict): Contains video input and output paths and metadata.

    Returns:
        dict: Latencies (in seconds), timestamps, and metadata.
    """
    latencies = {}
    timestamps = {}

    timestamps["starting_time"] = time()
    object_key = event['object_key']
    input_video_path = event['input_video_path']
    metadata = event['metadata']

    # Process video
    video_processing_latency, output_video_path = video_processing(object_key, input_video_path)
    latencies["function_execution"] = video_processing_latency

    timestamps["finishing_time"] = time()

    return {
        "latencies": latencies,
        "timestamps": timestamps,
        "metadata": metadata,
        "output_video_path": output_video_path
    }

def run_for_duration(event, duration=None, save_results=0):
    if duration:
        end_time = time() + duration
        while time() < end_time:
            result = main(event)
            # append results to a log file if save-results is set to true
            if save_results:
                with open("test.log", 'a') as f:
                    f.write(str(result) + '\n')
            # print(result)
            # sleep(1)  # Optional: sleep interval to prevent maxing out CPU
    else:
        result = main(event)
        # print(result)


if __name__ == "__main__":
    # Set up argparse to take duration as a command-line argument
    parser = argparse.ArgumentParser(description="Run image processing task for a specified duration.")
    parser.add_argument('--duration', type=int, help="Duration to run the task in seconds. Set to 0 for one iteration.")
    parser.add_argument('--save-results', type=int, help="Save results to a log file", required=False)


    # Parse the arguments
    args = parser.parse_args()

    event = {
        "object_key": "SampleVideo_1280x720_10mb.mp4",
        "input_video_path": "SampleVideo_1280x720_10mb.mp4",
        "metadata": {"description": "Example metadata"}
    }

    # Pass the duration parameter from user input
    run_for_duration(event, args.duration, args.save_results)
