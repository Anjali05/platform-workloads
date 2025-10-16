import csv
import ast
import os
import pandas as pd

#runtimes = ["host", "fc", "runc", "runsc-kvm"]
runtimes = ["host"]  
#funcbench = ["image_processing", "video_processing", "model_training", "face_detection", "cnn", "rnn"]
funcbench = ["video_processing", "cnn"]


variations = ["stress_ng_trashers"]
#variations = ["0_trashers", "7_trashers"]

stress_ng_enabled = True  # Set to True if stress-ng is enabled, False otherwise


def convert_log_to_csv(log_file, csv_file, workload):
    time = 0.0  # Initial time in seconds

    os.makedirs(os.path.dirname(csv_file), exist_ok=True)

    with open(log_file, "r") as infile, open(csv_file, "w", newline="") as outfile:
        csv_writer = csv.writer(outfile)
        # Write the header row
        csv_writer.writerow(["time", "latency", "latency_unit"])

        for line in infile:
            try:
                line = line.replace("\x00", "")  # Remove null bytes

                if workload == "cnn":
                    log_entry = ast.literal_eval(line.strip())
                    latency = float(log_entry.get("latency", 0.0))

                elif workload in ["face_detection", "image_processing", "rnn", "video_processing"]:
                    log_entry = ast.literal_eval(line.strip())
                    latency = float(log_entry.get("latencies", {}).get("function_execution", 0.0))

                else:
                    try:
                        latency = float(line.strip())
                    except ValueError:
                        print(f"Skipping invalid line: {line.strip()}")
                        continue

                # Write the current time (converted to minutes) and latency to the CSV
                time += latency
                csv_writer.writerow([time / 60, latency, "seconds"])

                # Increment time by the current latency
                
            except (ValueError, SyntaxError) as e:
                print(f"Skipping invalid line: {line.strip()} - {e}")


def calculate_perf_change(baseline_file, perf_file, output_dir):

        baseline_df = pd.read_csv(baseline_file)
        perf_df = pd.read_csv(perf_file)
        
        # remove first half of the rows in baseline_df
        baseline_df = baseline_df.iloc[len(baseline_df) // 2:] # for warm start comparison

        average_baseline = baseline_df['latency'].mean()

        # filter perf_df to only include rows where minutes <= 90
        perf_df = perf_df[perf_df['time'] <= 90]

        time_bin_size = 10
        perf_df["time_bin"] = (perf_df['time'] // time_bin_size).astype(int)

        # calculate the average ops_per_sec for each time bin in perf_df
        average_perf_per_bin = perf_df.groupby("time_bin")["latency"].mean().reset_index()
        average_perf_per_bin['time_range'] = average_perf_per_bin['time_bin'].apply(
            lambda x: f"[{x*time_bin_size}-{(x+1)*time_bin_size})"
        )

        # calculate the performance change in each time bin
        average_perf_per_bin['perf_gain_loss'] = ((average_perf_per_bin['latency'] - average_baseline) / average_baseline) * 100

        # save the perf_df to a new CSV file
        average_perf_per_bin.to_csv(os.path.join(output_dir, "perf_change_symmetrical.csv"), index=False)
     


if __name__ == "__main__":
    print("Starting conversion of log files to CSV format...")
    #runtimes = ["runsc-kvm"]
    #funcbench = ["image_processing", "video_processing", "model_training", "face_detection", "cnn", "rnn"]
    #funcbench = ["cnn", "rnn"]
 

    for workload in funcbench:
        for runtime in runtimes:
            for variation in variations:
                log_file = f"/mydata/locks-access-traces/ubuntu22/{runtime}/funcBench/cat_hyperthreading_enabled/{workload}/performance/{variation}/worker.log"
                csv_file = f"/mydata/locks-access-traces/ubuntu22/{runtime}/funcBench/cat_hyperthreading_enabled/{workload}/performance/{variation}/worker.csv"

                # check if the path exists
                if os.path.exists(f"/mydata/locks-access-traces/ubuntu22/{runtime}/funcBench/cat_hyperthreading_enabled/{workload}/performance/{variation}/"):

                    if not os.path.exists(log_file):
                        print(f"Log file '{log_file}' does not exist, skipping...")
                        continue

                    convert_log_to_csv(log_file, csv_file, workload)
                    print(f"Converted '{log_file}' to '{csv_file}'")
    
    if not stress_ng_enabled:
        #print("Stress-ng is not enabled, skipping performance change calculation.")
        # calculate_perf_change
        for workload in funcbench:
            for runtime in runtimes:
                baseline_file = f"/mydata/locks-access-traces/ubuntu22/{runtime}/funcBench/cat_hyperthreading_enabled/{workload}/perf/0_trashers/worker.csv"
                perf_file = f"/mydata/locks-access-traces/ubuntu22/{runtime}/funcBench/cat_hyperthreading_enabled/{workload}/perf/7_trashers/worker.csv"

                output_dir = f"/mydata/locks-access-traces/ubuntu22/{runtime}/funcBench/cat_hyperthreading_enabled/{workload}/perf"

                calculate_perf_change(baseline_file, perf_file, output_dir)
