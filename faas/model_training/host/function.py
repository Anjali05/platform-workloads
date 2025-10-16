import os
import re
import pandas as pd
import numpy as np
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
import joblib
from time import time
import argparse

# Regex for cleaning text
cleanup_re = re.compile('[^a-z]+')

def cleanup(sentence):
    """Clean up a sentence by removing non-alphabetic characters and converting to lowercase."""
    sentence = sentence.lower()
    sentence = cleanup_re.sub(' ', sentence).strip()
    return sentence

def train_logistic_model(dataset_path, model_save_path):
    """Train a logistic regression model on text data.

    Args:
        dataset_path (str): Path to the dataset CSV file.
        model_save_path (str): Path to save the trained model.

    Returns:
        float: Latency of the training process.
    """
    # Load the dataset
    df = pd.read_csv(dataset_path)

    # Preprocess the text data
    start = time()
    df['train'] = df['Text'].apply(cleanup)

    # Transform text to TF-IDF features
    tfidf_vect = TfidfVectorizer(min_df=100).fit(df['train'])
    train = tfidf_vect.transform(df['train'])

    # Train the Logistic Regression model
    model = LogisticRegression(max_iter=500)
    model.fit(train, df['Score'])

    # Measure latency
    latency = time() - start

    # Save the trained model
    joblib.dump(model, model_save_path)
    # print(f"Model saved to {model_save_path}")

    return latency

def run_for_duration(dataset_path, model_save_path, duration=None, output_path=None, save_results=0):
    if duration:
        end_time = time() + duration
        while time() < end_time:
            latency = train_logistic_model(dataset_path, model_save_path)
            if save_results:
                with open(output_path + "/test.log", 'a') as f:
                    f.write(f"{latency:.2f}\n")
            # print(f"Training completed in {latency:.2f} seconds")
            # sleep(1)  # Optional: sleep interval to prevent maxing out CPU
    else:
        latency = train_logistic_model(dataset_path, model_save_path)
        print(f"Training completed in {latency:.2f} seconds")


if __name__ == "__main__":
    # Set up argparse to take duration as a command-line argument
    parser = argparse.ArgumentParser(description="Run image processing task for a specified duration.")
    parser.add_argument('--duration', type=int, help="Duration to run the task in seconds. Set to 0 for one iteration.")
    parser.add_argument('--dataset-path', type=str, help="Dataset path")
    parser.add_argument('--out-path', type=str, help="Output path to test.log")

    parser.add_argument('--save-results', type=int, help="Save results to a log file", required=False)

    # Parse the arguments
    args = parser.parse_args()
    output_path = args.out_path


    # Paths for local dataset and model
    # dataset_path = "reviews20mb.csv" 
    dataset_path = args.dataset_path 
    model_save_path = output_path + "/logistic_model.joblib"  

    # Ensure the dataset exists
    if not os.path.exists(dataset_path):
        raise FileNotFoundError(f"Dataset not found at {dataset_path}")

    # Pass the duration parameter from user input
    run_for_duration(dataset_path, model_save_path, args.duration, output_path, args.save_results)

# if __name__ == "__main__":
#     # Paths for local dataset and model
#     dataset_path = "reviews10mb.csv"  # Replace with the path to amazon food review dataset
#     model_save_path = "logistic_model.joblib"  # Replace with your desired model save path

#     # Ensure the dataset exists
#     if not os.path.exists(dataset_path):
#         raise FileNotFoundError(f"Dataset not found at {dataset_path}")

#     # Train the model and measure latency
#     latency = train_logistic_model(dataset_path, model_save_path)
#     print(f"Training completed in {latency:.2f} seconds")
