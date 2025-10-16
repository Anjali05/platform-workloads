#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <sched.h>
#include <assert.h>
#include <string.h>
#include <sys/mman.h>
#include <errno.h>
#include <fcntl.h>
#include "vtime.h"

#ifndef __USE_GNU
#define __USE_GNU
#endif


/**
 * Allocates memory using mmap and measures the time taken.
 * @param amount Number of allocations.
 * @param alloc_size Size of each allocation.
 * @return Time taken for the allocation.
 */
float mem_alloc(size_t amount, size_t alloc_size) {
    struct timespec start, end;
    clock_gettime(CLOCK_REALTIME, &start);

    // printf("total alloc: %ld, alloc size: %ld\n", amount,alloc_size); 
    for(size_t i = 0; i < amount; i++) {
        char *addr = mmap(NULL, alloc_size, PROT_READ | PROT_WRITE, MAP_ANON | MAP_PRIVATE, -1, 0);
        //printf("Mapped at %p\n", addr);
        if(addr == MAP_FAILED) {
            printf("mmap failed: %s\n", strerror(errno));
            return -1;
        }
    }

    clock_gettime(CLOCK_REALTIME, &end);
    struct timespec diff_time = diff(start, end);
    float elapsed_time = diff_time.tv_sec + diff_time.tv_nsec / (float)1000000000;
    printf("Total allocation time = %.12f seconds\n", elapsed_time);
    return elapsed_time;
}

/**
 * Allocates memory using mmap, optionally touches the memory, and measures the time taken.
 * @param amount Number of allocations.
 * @param alloc_size Size of each allocation.
 * @param touch_option 1 to touch first page, 2 to touch one word per page.
 * @param unmap_option 1 to unmap memory after touch.
 * @return Time taken for the allocation and touch.
 */
float mem_alloc_with_touch(size_t amount, size_t alloc_size, int touch_option, int unmap_option) {
    struct timespec start, end, start_touch, end_touch, diff_time, diff_time_touch;
    // printf("total alloc: %ld, alloc size: %ld\n", amount,alloc_size);


    size_t page_size = getpagesize();
    float elapsed_time_touch = 0;
    char buf[4];
    memset(buf, 'A', 4);
    clock_gettime(CLOCK_REALTIME, &start);

    char **addrs = (char **)malloc(amount * sizeof(char *));
    if (addrs == NULL) {
        printf("malloc failed: %s\n", strerror(errno));
        return -1;
    }

    for(size_t i = 0; i < amount; i++) {
        char *addr = mmap(NULL, alloc_size, PROT_READ | PROT_WRITE, MAP_ANON | MAP_PRIVATE, -1, 0);
        if(addr == MAP_FAILED) {
            printf("mmap failed: %s\n", strerror(errno));
            return -1;
        }
        addrs[i] = addr;
        /*
        Case 1:
        Touching first page of the alocated memory*/
        if(touch_option == 1) {
            // printf("inside case 1 of touch\n");
            clock_gettime(CLOCK_REALTIME, &start_touch);
            strcpy(addr, "hello");
            if(strcmp(addr, "hello") != 0) {
                printf("Error reading: %s\n", strerror(errno));
            }
            clock_gettime(CLOCK_REALTIME, &end_touch);
            diff_time_touch = diff(start_touch, end_touch);
            elapsed_time_touch += diff_time_touch.tv_sec + diff_time_touch.tv_nsec / (float)1000000000; 
        } 
        
        /*
        Case 2:
        Touching one word(4 bytes) for each page
        */

        else if(touch_option == 2) {
            // printf("inside case 2 of touch\n");

            clock_gettime(CLOCK_REALTIME, &start_touch);
            for(size_t j = 0; j < alloc_size; j += page_size) {
                memcpy(addr + j, buf, 4);
            }
            clock_gettime(CLOCK_REALTIME, &end_touch);
            diff_time_touch = diff(start_touch, end_touch);
            elapsed_time_touch += diff_time_touch.tv_sec + diff_time_touch.tv_nsec / (float)1000000000;
        }

        // if(unmap_option == 1) {
            
        //     // printf("inside unmap\n");
        //     if(munmap(addr, alloc_size) != 0) {
        //         printf("munmap failed: %s\n", strerror(errno));
        //         return -1;
        //     }
        // }
    }

     if(unmap_option == 1) {
        for(size_t i = 0; i < amount; i++) {
            if(munmap(addrs[i], alloc_size) != 0) {
                printf("munmap failed: %s\n", strerror(errno));
                free(addrs);
                return -1;
            }
        }
    }

    free(addrs);

    clock_gettime(CLOCK_REALTIME, &end);
    printf("Total touch time = %.12f seconds\n", elapsed_time_touch);
    diff_time = diff(start, end);
    float elapsed_time = diff_time.tv_sec + diff_time.tv_nsec / (float)1000000000;
    printf("Total allocation time = %.12f seconds\n", elapsed_time - elapsed_time_touch);
    return elapsed_time;
}

/**
 * Main function.
 * Usage: ./memory <total> <mmap_size> <rounds> <option> <touch_option>
 * - <total>: Number of allocations, given as power of 2 (e.g., 10 for 1024 allocations).
 * - <mmap_size>: Size of each allocation, given as power of 2 (e.g., 12 for 4096 bytes).
 * - <option>: 1 for no touch, 2 for touch, 3 for touch and unmap.
 * - <touch_option>: 1 to touch first page, 2 to touch each page (only applicable for options 2 and 3).
  * - <rounds>: Number of rounds to repeat the allocation./* - <duration>: Duration in seconds to keep allocating memory.
 */
int main(int argc, char *argv[]) {
    if(argc < 6) {
        fprintf(stderr, "Usage: ./memory <total> <mmap_size> <option> <touch_option> <duration>\n");
        fprintf(stderr, "Options:\n 1 - No touch\n 2 - mmap and munmap, no touch\n 3 - Touch and unmap\n");
        fprintf(stderr, "Touch Options:\n 1 - Touch first page\n 2 - Touch each page\n");
        exit(EXIT_FAILURE);
    }
    
    size_t amount = (size_t)1 << atoi(argv[1]);
    size_t alloc_size = (size_t)1 << atoi(argv[2]);
   
    int option = atoi(argv[3]);
    // int munmap_option = atoi(argv[5]);
    int touch_option = atoi(argv[4]);
     // int rounds = atoi(argv[3]);
    int duration = atoi(argv[5]);
    int rounds = 0;

    //print all the passed arguments from argv
    // for(int i = 0; i < argc; i++) {
    //     printf("argv[%d]: %s\n", i, argv[i]);
    // }
    // printf("total alloc: %ld, alloc size: %ld\n", amount,alloc_size);

    float total_time = 0;
    struct timespec start_time, current_time;
    clock_gettime(CLOCK_REALTIME, &start_time);

    while(1) {
        clock_gettime(CLOCK_REALTIME, &current_time);
        struct timespec elapsed_time = diff(start_time, current_time);
        if(elapsed_time.tv_sec >= duration) {
            break;
        }

        switch(option) {
            case 1:
                total_time += mem_alloc(amount, alloc_size);
                rounds++;
                break;
            case 2:
                total_time += mem_alloc_with_touch(amount, alloc_size, 0, 1);
                rounds++;
                break;
            case 3:
                total_time += mem_alloc_with_touch(amount, alloc_size, touch_option, 1);
                rounds++;
                break;
            default:
                fprintf(stderr, "Invalid option: %d\n", option);
                exit(EXIT_FAILURE);
        }
   }

    // Iteration variant
    // float total_time = 0;

    // switch(option) {
    //     case 1:
    //         for(int i = 0; i < rounds; i++) {
    //             printf("round %d\n", i + 1);
    //             total_time += mem_alloc(amount, alloc_size);
    //         }
    //         break;
    //     case 2:
    //         for(int i = 0; i < rounds; i++) {
    //                 printf("round %d\n", i + 1);
    //                 total_time += mem_alloc_with_touch(amount, alloc_size, 0, 1);
    //             }
    //             break;
    //     case 3:
    //         for(int i = 0; i < rounds; i++) {
    //             printf("round %d\n", i + 1);
    //             total_time += mem_alloc_with_touch(amount, alloc_size, touch_option, 1);
    //         }
    //         break;
    //     default:
    //         fprintf(stderr, "Invalid option: %d\n", option);
    //         exit(EXIT_FAILURE);
    // }

    printf("Average for %d rounds: time elapsed = %.12f seconds\n", rounds, total_time / rounds);
    return 0;
}

/*
Example:
To run the program with 1024 allocations of 4096 bytes each, for 5 rounds, without touching the memory:
./memory 10 12 5 1 0

Here, `amount` = 1 << 10 = 1024 allocations, `alloc_size` = 1 << 12 = 4096 bytes.

To run with touching each page and unmapping after touch:
./memory 10 12 5 3 2
*/
