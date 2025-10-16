from tensorflow.keras.preprocessing import image
from tensorflow.keras.applications.resnet50 import preprocess_input, decode_predictions
import numpy as np
import uuid
from time import time

from squeezenet_host import SqueezeNet
import argparse

# Reference: https://github.com/ddps-lab/serverless-faas-workbench/wiki/classification-image

# tmp = "/tmp/"

def predict(img_local_path, tmp):

    # print("Loading model: " + img_local_path)
    start = time()
    # run for 10 times
    for _ in range(10):
        # Load the model
        model = SqueezeNet(weights='imagenet', tmp=tmp)
        model = SqueezeNet(weights='imagenet', tmp=tmp)
        img = image.load_img(img_local_path, target_size=(227, 227))
        x = image.img_to_array(img)
        x = np.expand_dims(x, axis=0)
        x = preprocess_input(x)
        preds = model.predict(x)
        res = decode_predictions(preds)
    latency = time() - start
    return latency, res

def main(args):
    object_key = args['object_key']
    image_path = args['image_path']  # Path to the input image file
    output_path = args['output_path']  # Path to save the output image file
    

    if not image_path:
        raise ValueError("Image path must be provided.")

    latency, result = predict(image_path, output_path)

    _tmp_dic = {x[1]: {'N': str(x[2])} for x in result[0]}

    return {"latency": latency}


def run_for_duration(event, duration=None, output_path=None, save_results=0):
    if duration:
        end_time = time() + duration
        while time() < end_time:
            result = main(event)
            # print(result)
            if save_results:
                with open(output_path + "/test.log", 'a') as f:
                    f.write(str(result) + '\n')
            # sleep(1)  # Optional: sleep interval to prevent maxing out CPU
    else:
        result = main(event)
        # print(result)


if __name__ == "__main__":
    # Set up argparse to take duration as a command-line argument
    parser = argparse.ArgumentParser(description="Run image processing task for a specified duration.")
    parser.add_argument('--duration', type=int, help="Duration to run the task in seconds. Set to 0 for one iteration.")
    parser.add_argument('--save-results', type=int, help="Save results to a log file", required=False)
    parser.add_argument('--out-path', type=str, help="Path to image.jpg and test.log", required=True)


    # Parse the arguments
    args = parser.parse_args()
    output_path = args.out_path

    event = {
        'image_path': output_path  + '/animal-dog.jpg',
        'object_key': output_path + '/squeezenet_weights_tf_dim_ordering_tf_kernels.h5',  # Update this path
        'output_path': output_path,
    }

    # Pass the duration parameter from user input
    run_for_duration(event, args.duration, output_path, args.save_results)
