#
# CDDL HEADER START
#
# The contents of this file are subject to the terms of the
# Common Development and Distribution License (the "License").
# You may not use this file except in compliance with the License.
#
# You can obtain a copy of the license at usr/src/OPENSOLARIS.LICENSE
# or http://www.opensolaris.org/os/licensing.
# See the License for the specific language governing permissions
# and limitations under the License.
#
# When distributing Covered Code, include this CDDL HEADER in each
# file and include the License file at usr/src/OPENSOLARIS.LICENSE.
# If applicable, add the following below this CDDL HEADER, with the
# fields enclosed by brackets "[]" replaced with your own identifying
# information: Portions Copyright [yyyy] [name of copyright owner]
#
# CDDL HEADER END
#
#
# Copyright 2008 Sun Microsystems, Inc.  All rights reserved.
# Use is subject to license terms.
#
# ident	"%Z%%M%	%I%	%E% SMI"

# Creates a fileset with 20,000 entries ($nfiles), but only preallocates
# 50% of the files.  Each file's size is set via a gamma distribution with
# a median size of 1KB ($filesize).
#
# The single thread then creates a new file and writes the whole file with
# 1MB I/Os.  The thread stops after 5000 files ($count/num of flowops) have
# been created and written to.

# Set the directory where files will be created
set $dir=/mydata/filebench_test

# Set the number of files, their size, and I/O size
set $nfiles=50000
set $filesize=4k
set $iosize=4k
set $nthreads=1

set mode quit firstdone

# Define the fileset with the required attributes
define fileset name=createfileset,path=$dir,filesize=$filesize,entries=$nfiles #,prealloc=50,reuse

# Define the process to create files
define process name=filecreate,instances=1
{
  thread name=filecreatethread,instances=$nthreads
  {
    # Create files from the fileset
    flowop createfile name=createfile1,filesetname=createfileset

    # Optional: Write to the file after creating it
    # flowop writewholefile name=writefile1

    # Close the file after creation
    flowop closefile name=closefile1
  }
}

# Run the workload for 120 seconds
run 120