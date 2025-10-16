import os
import pickle
import numpy as np
import torch
import rnn

from time import time
import argparse

"""
Language
 - Italian, German, Portuguese, Chinese, Greek, Polish, French
 - English, Spanish, Arabic, Crech, Russian, Irish, Dutch
 - Scottish, Vietnamese, Korean, Japanese
"""

# Reference: https://github.com/ddps-lab/serverless-faas-workbench/wiki/generating-names-rnn

def main(event):
    latencies = {}
    timestamps = {}

    timestamps["starting_time"] = time()

    language = event['language']
    start_letters = event['start_letters']
    parameter_path = event['model_parameter_path']  # Local path to the parameter file (e.g., rnn_params.pkl)
    model_path = event['model_path']  # Local path to the model file (e.g., rnn_model.pth)
    metadata = event['metadata']

    # Check if models are available locally
    if not os.path.isfile(parameter_path):
        raise FileNotFoundError(f"Parameter file not found: {parameter_path}")

    if not os.path.isfile(model_path):
        raise FileNotFoundError(f"Model file not found: {model_path}")

    start = time()
    
    for _ in range(2000):
        # Load model parameters
        with open(parameter_path, 'rb') as pkl:
            params = pickle.load(pkl)

        all_categories = params['all_categories']
        n_categories = params['n_categories']
        all_letters = params['all_letters']
        n_letters = params['n_letters']

        # Load and initialize the model
        rnn_model = rnn.RNN(n_letters, 128, n_letters, all_categories, n_categories, all_letters, n_letters)
        rnn_model.load_state_dict(torch.load(model_path))
        rnn_model.eval()

    # Generate samples
    output_names = list(rnn_model.samples(language, start_letters))

    latency = time() - start
    latencies["function_execution"] = latency
    timestamps["finishing_time"] = time()

    return {"latencies": latencies, "timestamps": timestamps, "metadata": metadata}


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
        "language": "English",
        "start_letters": "A",
        "model_parameter_path": output_path + "/rnn_params.pkl",
        "model_path": output_path + "/rnn_model.pth",
        "metadata": {"description": "Local test run"}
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
