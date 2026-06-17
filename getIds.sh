#!/bin/bash

# Set the starting month (e.g., 202407)
FILE_PAT_START=202407

# Get the current year and month
CURRENT_YEAR=$(date +%Y)
CURRENT_MONTH=$(date +%m)

# Parse the year and month from FILE_PAT_START
START_YEAR=${FILE_PAT_START:0:4}
START_MONTH=${FILE_PAT_START:4:2}

# Set variables for SFTP connection and file paths
SFTP_PORT=####            # Replace with your SFTP port
SFTP_USER="USERNAME"      # Replace with your SFTP username
SFTP_HOST="SFTP_HOST"     # Replace with your SFTP host
REMOTE_DIR="/REMOTE/DIR"  # Replace with your remote directory
LOCAL_DIR="/LOCAL/DIR"    # Replace with your local directory

# Check if the local directory exists, create it if it doesn't
if [ ! -d "$LOCAL_DIR" ]; then
  echo "Creating local directory: $LOCAL_DIR"
  mkdir -p "$LOCAL_DIR"
fi

# Generate the list of months between FILE_PAT_START and the current month
months_to_process=()
year=$START_YEAR
month=$START_MONTH

while [ $year -lt $CURRENT_YEAR ] || ([ $year -eq $CURRENT_YEAR ] && [ $month -le $CURRENT_MONTH ]); do
  # Format the year and month as YYYYMM
  formatted_month=$(printf "%04d%02d" $year $month)
  months_to_process+=("$formatted_month")

  # Increment the month, handle year rollover
  month=$((month + 1))
  if [ $month -gt 12 ]; then
    month=1
    year=$((year + 1))
  fi
done

# Start the SFTP session and download files for all months
sftp -vv -P $SFTP_PORT ${SFTP_USER}@${SFTP_HOST} <<EOF
lcd $LOCAL_DIR
cd $REMOTE_DIR
$(for m in "${months_to_process[@]}"; do echo "mget *$m*.csv"; done)
bye
EOF
