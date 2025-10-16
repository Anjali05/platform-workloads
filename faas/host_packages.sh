#!/bin/bash
apt-get update 
apt-get install -y libhdf5-103 libhdf5-dev ffmpeg libsm6 libxext6 libxrender1 libfontconfig1 libxrender-dev  libgl1 libglib2.0-0

pip3 install -r requirements.txt