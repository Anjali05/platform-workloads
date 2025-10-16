from time import time
import cv2
import os
import argparse

# Reference: https://github.com/ddps-lab/serverless-faas-workbench/wiki/video-face-detection

# tmp = "/tmp/"
FILE_NAME_INDEX = 0
FILE_PATH_INDEX = 2

def video_processing(object_key, video_path, model_path, tmp):
    file_name = object_key.split(".")[FILE_NAME_INDEX]
    result_file_path = tmp + file_name + '-detection.avi'

    video = cv2.VideoCapture(video_path)

    width = int(video.get(3))
    height = int(video.get(4))

    fourcc = cv2.VideoWriter_fourcc(*'XVID')
    out = cv2.VideoWriter(result_file_path, fourcc, 20.0, (width, height))

    face_cascade = cv2.CascadeClassifier(model_path)

    start = time()
    while video.isOpened():
        ret, frame = video.read()

        if ret:
            gray_frame = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)

            faces = face_cascade.detectMultiScale(gray_frame, 1.3, 5)

            for (x, y, w, h) in faces:
                cv2.rectangle(frame, (x, y), (x + w, y + h), (255, 0, 0), 2)
            out.write(frame)
        else:
            break

    latency = time() - start

    video.release()
    out.release()

    return latency, result_file_path

def main(event):
    latencies = {}
    timestamps = {}

    timestamps["starting_time"] = time()

    object_key = event['object_key']
    video_path = event['video_path']  # Path to the input video file
    model_path = event['model_path']  # Path to the Haar Cascade model file
    tmp = event['tmp'] + '/'  # Path to the temporary directory

    if not os.path.exists(video_path):
        raise FileNotFoundError(f"Video file not found: {video_path}")

    if not os.path.exists(model_path):
        raise FileNotFoundError(f"Model file not found: {model_path}")

    function_execution, result_file_path = video_processing(object_key, video_path, model_path, tmp)
    latencies["function_execution"] = function_execution

    timestamps["finishing_time"] = time()

    return {"latencies": latencies, "timestamps": timestamps, "result_file_path": result_file_path}

# Example usage:
if __name__ == "__main__":

    parser = argparse.ArgumentParser(description="Run image processing task for a specified duration.")
    parser.add_argument('--duration', type=int, help="Duration to run the task in seconds. Set to 0 for one iteration.")
    parser.add_argument('--save-results', type=int, help="Save results to a log file", required=False)
    parser.add_argument('--out-path', type=str, help="Path to image.jpg and test.log", required=True)



    # Parse the arguments
    args = parser.parse_args()
    duration = args.duration   
    output_path = args.out_path 

    event = {
        'object_key': 'SampleVideo_1280x720_10mb.mp4',
        'video_path': output_path + '/SampleVideo_1280x720_10mb.mp4',  # Update this path
        'model_path': output_path + '/haarcascade_frontalface_default.xml',  # Update this path
        'tmp': output_path
    }


    if duration:
        end_time = time() + duration
        while time() < end_time:
            result = main(event)
            if args.save_results:
                with open(output_path + "/test.log", 'a') as f:
                    f.write(str(result) + '\n')
            # print(result)

    else:
        result = main(event)
        # print(result)
    # result = main(event)
    # print(result)
