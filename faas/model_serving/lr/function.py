import os
import re
import pandas as pd
from sklearn.feature_extraction.text import TfidfVectorizer
import joblib
from time import time

# Reference: https://github.com/ddps-lab/serverless-faas-workbench/wiki/ml_lr_prediction

# Regex pattern for text cleaning
cleanup_re = re.compile('[^a-z]+')

def cleanup(sentence):
    """
    Cleans a sentence by converting to lowercase and removing non-alphabetical characters.
    """
    sentence = sentence.lower()
    sentence = cleanup_re.sub(' ', sentence).strip()
    return sentence

def main(args):
    """
    Main function to preprocess input text, apply a pre-trained model, and return predictions.
    Args:
        args (dict): A dictionary containing keys:
            - x: The input text.
            - dataset_path: Path to the CSV dataset file.
            - model_path: Path to the pre-trained model file.

    Returns:
        dict: A dictionary containing the prediction and latency.
    """
    x = args['x']
    dataset_path = args['dataset_path']
    model_path = args['model_path']

    # Check if model file exists
    if not os.path.isfile(model_path):
        raise FileNotFoundError(f"Model file not found: {model_path}")

    # Check if dataset file exists
    if not os.path.isfile(dataset_path):
        raise FileNotFoundError(f"Dataset file not found: {dataset_path}")

    # Load dataset
    dataset = pd.read_csv(dataset_path)

    start = time()

    # Preprocess input text
    df_input = pd.DataFrame({'x': [x]})
    df_input['x'] = df_input['x'].apply(cleanup)

    # Preprocess dataset
    if 'Text' not in dataset.columns:
        raise ValueError("Dataset must contain a 'Text' column for training.")
    dataset['train'] = dataset['Text'].apply(cleanup)

    # Fit TF-IDF vectorizer on the dataset
    tfidf_vect = TfidfVectorizer(min_df=100).fit(dataset['train'])

    # Transform input text using the fitted vectorizer
    X = tfidf_vect.transform(df_input['x'])

    # Load pre-trained model
    model = joblib.load(model_path)

    # Make predictions
    y = list(model.predict(X))

    latency = time() - start

    return {'y': str(y), 'latency': latency}

# Example usage
if __name__ == "__main__":
    # args = {
    #     'x': "Sample input text to classify",
    #     'dataset_path': "/mydata/serverless-lock-analysis/function-bench/dataset/amzn_fine_food_reviews/reviews20mb.csv",
    #     'model_path': "/mydata/serverless-lock-analysis/function-bench/dataset/model/lr_model.pk"
    # }

    # result = main(args)
    # print(result)

    # load model
    model_path = "/mydata/serverless-lock-analysis/function-bench/dataset/model/lr_model.pk"
    model = joblib.load(model_path)
    print(model)
    
