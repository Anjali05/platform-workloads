import re
import csv
import os
import pandas as pd

# Base directory for results
res_base_dir = "/mydata/locks-access-traces/ubuntu22"

# List of runtimes and variations
runtimes = ["host", "runc", "runsc-kvm", "fc"]
# runtimes = ["host"]
variations = ["0_trashers", "7_trashers"]
# variations = ["9_trashers"]


# Regular expression patterns to extract the desired values
patterns = {
    "events_per_second": re.compile(r"events per second:\s+([\d\.]+)"),
    "total_time": re.compile(r"total time:\s+([\d\.]+)s"),
    "total_events": re.compile(r"total number of events:\s+(\d+)"),
    "min_latency": re.compile(r"min:\s+([\d\.]+)"),
    "avg_latency": re.compile(r"avg:\s+([\d\.]+)"),
    "max_latency": re.compile(r"max:\s+([\d\.]+)"),
    "95th_percentile_latency": re.compile(r"95th percentile:\s+([\d\.]+)"),
}

def post_process():
    # Process each runtime and variation
    for runtime in runtimes:
        for variation in variations:
            # Define the log file path
            res_dir = os.path.join(res_base_dir, runtime, "sysbench/cat_hyperthreading_enabled/perf", variation)
            filename = os.path.join(res_dir, "worker.log")


            # Check if the log file exists
            if not os.path.exists(filename):
                print(f"Log file {filename} does not exist.")
                continue

            # Read the sysbench output from the log file
            with open(filename, "r") as file:
                sysbench_output = file.read()

            # Initialize an empty list to hold the parsed data
            data = []

            # Process each test block separately, allowing for different sysbench versions
            for match in re.finditer(r"(sysbench \d+\.\d+\.\d+.*?Threads fairness:\s+events \(avg/stddev\):.*?\n)", sysbench_output, re.DOTALL):
                test_output = match.group(1)
                
                # Extract the values using the regex patterns
                row = {
                    key: pattern.search(test_output).group(1) if pattern.search(test_output) else 'N/A'
                    for key, pattern in patterns.items()
                }
                data.append(row)

            # Define the CSV file name
            csv_file = os.path.join(res_dir, "worker.csv")

            # Write the data to the CSV file
            with open(csv_file, "w", newline="") as csvfile:
                writer = csv.DictWriter(csvfile, fieldnames=patterns.keys())
                writer.writeheader()
                writer.writerows(data)

            print(f"Data written to {csv_file}")

def add_timestamp():

     for runtime in runtimes:
        for variation in variations:
            # Define the log file path
            res_dir = os.path.join(res_base_dir, runtime, "sysbench/cat_hyperthreading_enabled/perf", variation)
            filename = os.path.join(res_dir, "worker.csv")

            # check if the CSV file exists

            if not os.path.exists(filename):
                print(f"CSV file {filename} does not exist.")
                continue

            df = pd.read_csv(filename)

            # Calculate the cumulative sum of the 'total_time' column
            df['cumulative_time'] = df['total_time'].cumsum()

            # add a column for minutes
            df['minutes'] = df['cumulative_time'] / 60

            # Display the updated DataFrame
            # print(df)

            csv_file = os.path.join(res_dir, "worker_timestamps.csv")

            # Optionally, save the updated DataFrame to a new CSV file
            df.to_csv(csv_file, index=False)
            print(f"Data written to {csv_file}")
         
def process_fork():
    # Process each runtime and variation
    for runtime in runtimes:
        for variation in variations:
            # Define the log file path
            res_dir = os.path.join(res_base_dir, runtime, "stress-ng-fork/cat_hyperthreading_enabled/perf", variation)
            filename = os.path.join(res_dir, "worker.csv")

            if not os.path.exists(filename):
                print(f"CSV file {filename} does not exist.")
                continue

            df = pd.read_csv(filename)

            # Calculate the cumulative sum of the 'real_time_secs' column
            df['cumulative_time'] = df['real_time_secs'].cumsum()

            # add a column for minutes
            df['minutes'] = df['cumulative_time'] / 60

            # Display the updated DataFrame
            # print(df)

            csv_file = os.path.join(res_dir, "worker_timestamps.csv")

            # Optionally, save the updated DataFrame to a new CSV file
            df.to_csv(csv_file, index=False)
            print(f"Data written to {csv_file}")

def calculate_perf_change(choice):

    # load the CSV file for 0 trashers and 7 trashers

    for runtime in runtimes:

        if choice == "sysbench":
            baseline_file = os.path.join(res_base_dir, runtime, "sysbench/cat_hyperthreading_enabled/perf", "0_trashers", "worker_timestamps.csv")
            perf_file = os.path.join(res_base_dir, runtime, "sysbench/cat_hyperthreading_enabled/perf", "7_trashers", "worker_timestamps.csv")
                    # calculate the performance change in every ten minutes window by comparing to the average baseline 
            baseline_df = pd.read_csv(baseline_file)
            perf_df = pd.read_csv(perf_file)
            

            # remove first half of the rows in baseline_df
            baseline_df = baseline_df.iloc[len(baseline_df) // 2:]  # for warm start comparison

            average_baseline = baseline_df['events_per_second'].mean()

            # filter perf_df to only include rows where minutes <= 70
            perf_df = perf_df[perf_df['minutes'] <= 90]

            time_bin_size = 10
            perf_df["time_bin"] = (perf_df['minutes'] // time_bin_size).astype(int)

            # calculate the average events per second for each time bin in perf_df
            average_perf_per_bin = perf_df.groupby("time_bin")["events_per_second"].mean().reset_index()
            average_perf_per_bin['time_range'] = average_perf_per_bin['time_bin'].apply(
                lambda x: f"[{x*time_bin_size}-{(x+1)*time_bin_size})"
            )

            # calculate the performance change in each time bin
            average_perf_per_bin['perf_gain_loss'] = ((average_perf_per_bin['events_per_second'] - average_baseline) / average_baseline) * 100


            # save the perf_df to a new CSV file
            average_perf_per_bin.to_csv(os.path.join(res_base_dir, runtime, "sysbench/cat_hyperthreading_enabled/perf", "perf_change_symmetrical.csv"), index=False)




        elif choice == "fork":
            baseline_file = os.path.join(res_base_dir, runtime, "stress-ng-fork/cat_hyperthreading_enabled/perf", "0_trashers", "worker_timestamps.csv")
            perf_file = os.path.join(res_base_dir, runtime, "stress-ng-fork/cat_hyperthreading_enabled/perf", "7_trashers", "worker_timestamps.csv")



   

if __name__ == "__main__":

    # take choice as an argument for sysbench or fork
    choice = input("Enter 'fork' for stress-ng-fork or 'sysbench' for sysbench: ").strip().lower()

    if choice == "fork":
        process_fork()
        
    elif choice == "sysbench":
        post_process()
        add_timestamp()
        calculate_perf_change(choice)
