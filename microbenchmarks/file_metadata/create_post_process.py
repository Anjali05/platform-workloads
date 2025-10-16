import re
import csv, os
import pandas as pd

# Define regex patterns
version_pattern = re.compile(r'Filebench Version (\d+\.\d+\.\d+)')
io_summary_pattern = re.compile(r'IO Summary: (\d+) ops, ([\d.]+) ops/s,.*\s+([\d.]+)ms latency')
close_ops_pattern = re.compile(r'closefile1\s+(\d+)ops\s+([\d.]+)ops/s')
create_ops_pattern = re.compile(r'createfile1\s+(\d+)ops\s+([\d.]+)ops/s')
run_time_pattern = re.compile(r'Run took (\d+) seconds')
shutdown_pattern = re.compile(r'\d+: ([\d.]+): Per-Operation Breakdown')

runtimes = ["host", "fc", "runc"] #, "runsc-kvm"]
variations = ["0_trashers", "7_trashers"]
res_base_dir = "/mydata/locks-access-traces/ubuntu22"

# Function to extract data from the logs
def extract_metrics(log_content):
    rounds = []
    timestsamp_seconds = 0  # Tracks cumulative runtime in seconds

    # Split log content at ": Shutting down processes"
    sections = log_content.split(': Shutting down processes')
    
    for section in sections:
        # Find version, IO summary, and runtime in each section
        version_match = version_pattern.search(section)
        io_summary_match = io_summary_pattern.search(section)
        run_time_match = run_time_pattern.search(section)
        timestsamp_match = shutdown_pattern.search(section)


        if version_match and io_summary_match:
            # Extract main IO summary details
            ops = int(io_summary_match.group(1))
            ops_per_sec = float(io_summary_match.group(2))
            latency = float(io_summary_match.group(3))

            # Extract runtime duration
            run_time_seconds = int(run_time_match.group(1)) if run_time_match else None

            # Increment cumulative time
            shutdown_timestamp = float(timestsamp_match.group(1))
            timestsamp_seconds += shutdown_timestamp
            timestsamp_mins = timestsamp_seconds / 60  # Convert to minutes

            # Search for closefile1 and createfile1 operations in the section
            close_ops_match = close_ops_pattern.search(section)
            create_ops_match = create_ops_pattern.search(section)

            if close_ops_match and create_ops_match:
                close_ops = int(close_ops_match.group(1))
                close_ops_per_sec = float(close_ops_match.group(2))
                create_ops = int(create_ops_match.group(1))
                create_ops_per_sec = float(create_ops_match.group(2))
            else:
                # If no match is found, set default values
                close_ops = close_ops_per_sec = create_ops = create_ops_per_sec = 0

            rounds.append({
                'ops': ops,
                'ops_per_sec': ops_per_sec,
                'latency': latency,
                'close_ops': close_ops,
                'close_ops_per_sec': close_ops_per_sec,
                'create_ops': create_ops,
                'create_ops_per_sec': create_ops_per_sec,
                'run_time_seconds': run_time_seconds,
                'timestamp_minutes': timestsamp_mins
            })
    
    return rounds

# Function to write extracted metrics to a CSV file
def write_to_csv(metrics, filename):
    with open(filename, mode='w', newline='') as csvfile:
        fieldnames = ['round', 'ops', 'ops_per_sec', 'latency', 'close_ops', 'close_ops_per_sec', 'create_ops', 'create_ops_per_sec', 'run_time_seconds', 'timestamp_minutes']
        writer = csv.DictWriter(csvfile, fieldnames=fieldnames)
        writer.writeheader()
        for i, round_data in enumerate(metrics, 1):
            writer.writerow({'round': i, **round_data})

# Function to read the log content from a file
def read_log_file(file_path):
    with open(file_path, 'r') as log_file:
        return log_file.read()


def calculate_perf_change():

    for runtime in runtimes:
        baseline_file = os.path.join(res_base_dir, runtime, "file_metadata/cat_hyperthreading_enabled/createfiles/perf", "0_trashers", "worker.csv")
        perf_file = os.path.join(res_base_dir, runtime, "file_metadata/cat_hyperthreading_enabled/createfiles/perf", "7_trashers", "worker.csv")

        baseline_df = pd.read_csv(baseline_file)
        perf_df = pd.read_csv(perf_file)

        # remove first half of the rows in baseline_df
        baseline_df = baseline_df.iloc[len(baseline_df) // 2:]  # for warm start comparison
        average_baseline = baseline_df['ops_per_sec'].mean()

        # filter perf_df to only include rows where minutes <= 90
        perf_df = perf_df[perf_df['timestamp_minutes'] <= 90]

        time_bin_size = 10
        perf_df["time_bin"] = (perf_df['timestamp_minutes'] // time_bin_size).astype(int)

        # calculate the average ops_per_sec for each time bin in perf_df
        average_perf_per_bin = perf_df.groupby("time_bin")["ops_per_sec"].mean().reset_index()
        average_perf_per_bin['time_range'] = average_perf_per_bin['time_bin'].apply(
            lambda x: f"[{x*time_bin_size}-{(x+1)*time_bin_size})"
        )

        # calculate the performance change in each time bin
        average_perf_per_bin['perf_gain_loss'] = ((average_perf_per_bin['ops_per_sec'] - average_baseline) / average_baseline) * 100

        # save the perf_df to a new CSV file
        average_perf_per_bin.to_csv(os.path.join(res_base_dir, runtime, "file_metadata/cat_hyperthreading_enabled/createfiles/perf", "perf_change_symmetrical.csv"), index=False)
         


def post_process():

    for variation in variations:
        for runtime in runtimes:
            # Construct the log file path
            log_file_path = f"/mydata/locks-access-traces/ubuntu22/{runtime}/file_metadata/cat_hyperthreading_enabled/createfiles/perf/{variation}/worker.log"
            if not os.path.exists(log_file_path):
                continue
            
            log_content = read_log_file(log_file_path)


            # Extract metrics and write to CSV
            metrics = extract_metrics(log_content)
            csv_file_path = f"/mydata/locks-access-traces/ubuntu22/{runtime}/file_metadata/cat_hyperthreading_enabled/createfiles/perf/{variation}/worker.csv"
            write_to_csv(metrics, csv_file_path)

            print(f"Metrics have been written to '{csv_file_path}'.")

if __name__ == "__main__":
    post_process()
    calculate_perf_change()

