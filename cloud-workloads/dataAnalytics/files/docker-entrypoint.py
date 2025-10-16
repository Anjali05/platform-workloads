#!/usr/bin/env python3

import os
import sys
import subprocess
import argparse
import shutil

def cleanup_hadoop_data():
    """Clean up Hadoop data directories if they exist"""
    hadoop_dirs = [
        '/root/hdfs/namenode',
        '/root/hdfs/datanode'
    ]
    
    for dir_path in hadoop_dirs:
        if os.path.exists(dir_path):
            print(f"Cleaning up {dir_path}...")
            try:
                # Remove contents but keep directory structure
                for item in os.listdir(dir_path):
                    item_path = os.path.join(dir_path, item)
                    if os.path.isfile(item_path) or os.path.islink(item_path):
                        os.unlink(item_path)
                    elif os.path.isdir(item_path):
                        shutil.rmtree(item_path)
                print(f"Successfully cleaned {dir_path}")
            except Exception as e:
                print(f"Error cleaning {dir_path}: {e}")
        else:
            print(f"Directory {dir_path} does not exist, skipping cleanup")

def main():
    args = sys.argv[1:]
    
    # Check if --master argument is present
    is_master = any(arg.startswith('--master') for arg in args)
    
    if is_master:
        print("Master mode detected, cleaning Hadoop data directories...")
        cleanup_hadoop_data()
    else:
        print("Not in master mode, skipping Hadoop data cleanup")
    
    # Parse other arguments
    parser = argparse.ArgumentParser()
    parser.add_argument("--yarn-cores", help="YARN: number of cores for yarn", default=8)
    parser.add_argument("--mapreduce-mem", help="MAP_REDUCE: memory per mapreduce worker", default=2096)

    args_parsed, unknown = parser.parse_known_args()

    yarn_max_mem = int(args_parsed.mapreduce_mem) * int(args_parsed.yarn_cores)
    args.append("--yarn-mem=" + str(yarn_max_mem + 812))

    print("Final arguments: " + str(args))
    subprocess.call(['./hadoop-start.py'] + args)

if __name__ == "__main__":
    main()