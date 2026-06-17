# Define the variable with the PEM content
$PemContent = @"
-----BEGIN RSA PRIVATE KEY-----

-----END RSA PRIVATE KEY-----
"@

# Get the current user's name without the domain part
$User = whoami
$OUser = $User.Replace('DOMAIN\', '')  # Replace DOMAIN with your domain if needed

# Creates a directory for the PEM file
$PemDirectory = "C:\Users\$OUser\Documents\PemFile"  # Generic path
if (-Not (Test-Path -Path $PemDirectory)) {
    New-Item -Path $PemDirectory -ItemType Directory -Force
}

# Save the PEM content to a file with ASCII encoding
$PemFilePath = "$PemDirectory\serverkey.pem"
$PemContent | Out-File -FilePath $PemFilePath -Encoding ASCII

# Set the file permissions
icacls.exe $PemFilePath /setowner "$env:USERNAME"
icacls.exe $PemFilePath /inheritance:r
icacls.exe $PemFilePath /grant:r "$($env:USERNAME):(F)"

# Calculate the date three months ago and format it as "YYYYMM"
$CalculatedDate = (Get-Date).AddMonths(-3)
$FinalString ="{0:D4}{1:D2}" -f $CalculatedDate.Year, $CalculatedDate.Month
Write-Host "Processing files from " $FinalString " onward"

# Define SSH and SCP parameters 
$Username = "REMOTE_USER"                  # Replace with remote username
$IPAddress = "REMOTE_IP"                   # Replace with remote server IP
$RemoteScriptPath = "/remote/path/getapp_ids.sh"  # Remote script path
$CYear = (Get-Date).Year

$newFilePattern = "$FinalString"
$DestinationDirectory = "C:\Users\$OUser\Local\Files\$CYear"  # Local destination folder

$RemoteDirectory = "/remote/path/*.csv"  # Remote directory path

# Update the File_Pat variable in the remote script
$changeCommand = "sed -i 's|^FILE_PAT_START=[[:space:]]*.*|FILE_PAT_START=$newFilePattern|g' $RemoteScriptPath"
$SSHChangeCommand = "ssh -i `"$PemFilePath`" $Username@$IPAddress `"$changeCommand`""

# Execute the command to update the FILE_PAT_START in the remote script
Write-Host "Updating the FILE_PAT_START in the remote script"
Invoke-Expression $SSHChangeCommand

# Execute the remote script
$SSHCommand = "ssh -i `"$PemFilePath`" $Username@$IPAddress $RemoteScriptPath"
Write-Host "Executing the remote script"
Invoke-Expression $SSHCommand

# SCP operation to copy files from the remote server
Write-Host "Copying files using SCP"
$SCPCommand = "scp -i `"$PemFilePath`" $Username@$IPAddress:`"$RemoteDirectory`" `"$DestinationDirectory`""
Invoke-Expression $SCPCommand

# Move all CSV files to the Archive directory on the remote server
Write-Host "Moving .csv files to Archive"
$ArchiveDirectory = "/remote/archive/path"
$MoveCommand = "ssh -i `"$PemFilePath`" $Username@$IPAddress `"mv /remote/path/*.csv $ArchiveDirectory/`""
Invoke-Expression $MoveCommand

# Delete the PEM file after use
Write-Host "Deleting Pem File"
Remove-Item -Path $PemFilePath -Force

# Pause the script execution
pause
