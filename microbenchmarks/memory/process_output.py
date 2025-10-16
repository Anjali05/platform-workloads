import csv
import pandas as pd
import os

# Input string
# data = """
# Total touch time = 139.905136108398 seconds
# Total allocation time = 68.209564208984 seconds
# Total touch time = 145.966018676758 seconds
# Total allocation time = 64.532928466797 seconds
# Total touch time = 152.514663696289 seconds
# Total allocation time = 62.090805053711 seconds
# Total touch time = 149.840942382812 seconds
# Total allocation time = 61.929809570312 seconds
# Total touch time = 150.250930786133 seconds
# Total allocation time = 61.561904907227 seconds
# Total touch time = 150.626556396484 seconds
# Total allocation time = 59.572998046875 seconds
# Total touch time = 150.991088867188 seconds
# Total allocation time = 60.022537231445 seconds
# Total touch time = 151.294830322266 seconds
# Total allocation time = 59.834655761719 seconds
# Total touch time = 151.808563232422 seconds
# Total allocation time = 59.688262939453 seconds
# Total touch time = 152.108261108398 seconds
# Total allocation time = 59.503250122070 seconds
# Total touch time = 152.096633911133 seconds
# Total allocation time = 63.153442382812 seconds
# Total touch time = 148.031646728516 seconds
# Total allocation time = 61.671325683594 seconds
# Total touch time = 151.858154296875 seconds
# Total allocation time = 58.353851318359 seconds
# Total touch time = 152.100006103516 seconds
# Total allocation time = 60.223632812500 seconds
# Total touch time = 151.694229125977 seconds
# Total allocation time = 60.970672607422 seconds
# Total touch time = 149.358535766602 seconds
# Total allocation time = 62.963333129883 seconds
# Total touch time = 153.169464111328 seconds
# Total allocation time = 58.601608276367 seconds
# Total touch time = 150.651260375977 seconds
# Total allocation time = 63.243286132812 seconds
# Total touch time = 150.596084594727 seconds
# Total allocation time = 61.864151000977 seconds
# Total touch time = 150.683288574219 seconds
# Total allocation time = 64.217559814453 seconds
# Average for 20 rounds: time elapsed = 211.887771606445 seconds
# """

res_base_dir = "/mydata/locks-access-traces/ubuntu22"
runtimes = ["host", "runc", "runsc-kvm", "fc"]
#runtimes = ["fc"]


def process_output():
    
    #runtimes = ["runsc-kvm"]

    for runtime in runtimes:

        variations = ["0_trashers", "7_trashers"]

        
        for variation in variations:
            alloc_sizes = ["1MB_total_16GB" , "8KB_total_16GB"]
            
            for alloc_size in alloc_sizes:
                res_dir = f"{res_base_dir}/{runtime}/mem_micro/cat_hyperthreading_enabled/{alloc_size}/perf/{variation}/"
                filename = f"{res_dir}worker.log"
                
                try:
                    with open(filename, 'r') as file:
                        data = file.read()

                    # Split input string into lines
                    lines = data.strip().split('\n')

                    # Initialize lists to store times
                    touch_times = []
                    alloc_times = []

                    # Parse lines
                    for i in range(0, len(lines) - 1, 2):
                        touch_time = float(lines[i].split('=')[1].strip().split()[0])
                        alloc_time = float(lines[i + 1].split('=')[1].strip().split()[0])
                        touch_times.append(touch_time)
                        alloc_times.append(alloc_time)
                    
                    # csv file already exists, delete it
                    if os.path.exists(f"{res_dir}worker.csv"):
                        os.remove(f"{res_dir}worker.csv")

                    # Write to CSV
                    with open(f"{res_dir}worker.csv", 'w', newline='') as csvfile:
                        fieldnames = ['round', 'alloc_time', 'touch_time', 'total_time']
                        writer = csv.DictWriter(csvfile, fieldnames=fieldnames)
                        
                        writer.writeheader()
                        for round_num, (alloc_time, touch_time) in enumerate(zip(alloc_times, touch_times), start=1):
                            total_time = alloc_time + touch_time
                            writer.writerow({'round': round_num, 'alloc_time': alloc_time, 'touch_time': touch_time, 'total_time': total_time})

                    print(f"Results written to {res_dir}worker.csv")
                
                except FileNotFoundError:
                    print(f"File {filename} not found. Skipping.")
                except Exception as e:
                    print(f"An error occurred while processing {filename}: {e}")

def add_timestamps():

    for runtime in runtimes:
        #variations = ["0_trashers", "7_trashers"]
        variations = ["0_trashers"]

        
        for variation in variations:
            alloc_sizes = ["1MB_total_16GB", "8KB_total_16GB"]
            
            for alloc_size in alloc_sizes:
                res_dir = f"{res_base_dir}/{runtime}/mem_micro/cat_hyperthreading_enabled/{alloc_size}/perf/{variation}/"
                filename = f"{res_dir}worker.csv"

                try:
                    df = pd.read_csv(filename)
                    
                    # Compute the cumulative sum of the total_time column for monotonic timestamps in seconds
                    df['timestamp_seconds'] = df['total_time'].cumsum()

                    # Convert the timestamps to minutes
                    df['timestamp_minutes'] = df['timestamp_seconds'] / 60

                except FileNotFoundError:
                    print(f"File {filename} not found. Skipping.")
                except Exception as e:
                    print(f"An error occurred while processing {filename}: {e}")
                
                if os.path.exists(f"{res_dir}worker_timestamps.csv"):
                    os.remove(f"{res_dir}worker_timestamps.csv")

                # Write to CSV
                with open(f"{res_dir}worker_timestamps.csv", 'w', newline='') as csvfile:
                    df.to_csv(csvfile, index=False)



    return


def calculate_perf_change():

    for runtime in runtimes:
        alloc_sizes = ["1MB_total_16GB", "8KB_total_16GB"]

        for alloc_size in alloc_sizes:

            baseline_file = os.path.join(res_base_dir, runtime, "mem_micro/cat_hyperthreading_enabled", alloc_size, "perf/0_trashers", "worker_timestamps.csv")
            perf_file = os.path.join(res_base_dir, runtime, "mem_micro/cat_hyperthreading_enabled", alloc_size, "perf/7_trashers", "worker_timestamps.csv")
                    # calculate the performance change in every ten minutes window by comparing to the average baseline 
            baseline_df = pd.read_csv(baseline_file)
            perf_df = pd.read_csv(perf_file)

            # remove first half of the rows in baseline_df
            baseline_df = baseline_df.iloc[len(baseline_df) // 2:]  # for warm start comparison
            average_baseline = baseline_df['total_time'].mean()

            # filter perf_df to only include rows where minutes <= 70
            perf_df = perf_df[perf_df['timestamp_minutes'] <= 90]

            time_bin_size = 10
            perf_df["time_bin"] = (perf_df['timestamp_minutes'] // time_bin_size).astype(int)

            # calculate the average total_time for each time bin in perf_df
            average_perf_per_bin = perf_df.groupby("time_bin")["total_time"].mean().reset_index()
            average_perf_per_bin['time_range'] = average_perf_per_bin['time_bin'].apply(
                lambda x: f"[{x*time_bin_size}-{(x+1)*time_bin_size})"
            )

            # calculate the performance change in each time bin
            average_perf_per_bin['perf_gain_loss'] = ((average_perf_per_bin['total_time'] - average_baseline) / average_baseline) * 100


            # save the perf_df to a new CSV file
            average_perf_per_bin.to_csv(os.path.join(res_base_dir, runtime, "mem_micro/cat_hyperthreading_enabled", alloc_size, "perf/perf_change_symmetrical.csv"), index=False)


if __name__ == "__main__":
    process_output()
    add_timestamps()
    calculate_perf_change()


