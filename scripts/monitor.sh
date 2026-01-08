#!/bin/bash

##############################################################################
# System Monitoring Script
# Purpose: Collect CPU, memory, disk usage and alert on threshold violations
# Author: Your Name
# Date: 2026-01-06
##############################################################################

# Configuration
LOG_DIR="/var/log/bastion-monitor"
LOG_FILE="${LOG_DIR}/system_monitor.log"
ALERT_LOG="${LOG_DIR}/alerts.log"
EMAIL_ALERT="your-email@example.com"  # Change this

# Thresholds
CPU_THRESHOLD=80
MEMORY_THRESHOLD=85
DISK_THRESHOLD=90

# Create log directory if it doesn't exist
mkdir -p "$LOG_DIR"

# Function to get timestamp
get_timestamp() {
    date '+%Y-%m-%d %H:%M:%S'
}

# Function to log messages
log_message() {
    echo "[$(get_timestamp)] $1" | tee -a "$LOG_FILE"
}

# Function to send alert
send_alert() {
    local alert_message="$1"
    echo "[$(get_timestamp)] ALERT: $alert_message" | tee -a "$ALERT_LOG"
    
    # Uncomment to enable email alerts (requires mail utility)
    # echo "$alert_message" | mail -s "Bastion Host Alert" "$EMAIL_ALERT"
    
    # Log to syslog as well
    logger -t bastion-monitor "ALERT: $alert_message"
}

# Function to check CPU usage
check_cpu() {
    # Get CPU usage (100 - idle percentage)
    cpu_usage=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)
    cpu_usage=${cpu_usage%.*}  # Convert to integer
    
    log_message "CPU Usage: ${cpu_usage}%"
    
    if [ "$cpu_usage" -gt "$CPU_THRESHOLD" ]; then
        send_alert "High CPU usage detected: ${cpu_usage}% (Threshold: ${CPU_THRESHOLD}%)"
    fi
    
    echo "$cpu_usage"
}

# Function to check memory usage
check_memory() {
    # Get memory usage percentage
    memory_usage=$(free | grep Mem | awk '{printf("%.0f", $3/$2 * 100)}')
    
    log_message "Memory Usage: ${memory_usage}%"
    
    if [ "$memory_usage" -gt "$MEMORY_THRESHOLD" ]; then
        send_alert "High memory usage detected: ${memory_usage}% (Threshold: ${MEMORY_THRESHOLD}%)"
    fi
    
    echo "$memory_usage"
}

# Function to check disk usage
check_disk() {
    # Get disk usage for root partition
    disk_usage=$(df -h / | awk 'NR==2 {print $5}' | cut -d'%' -f1)
    
    log_message "Disk Usage: ${disk_usage}%"
    
    if [ "$disk_usage" -gt "$DISK_THRESHOLD" ]; then
        send_alert "High disk usage detected: ${disk_usage}% (Threshold: ${DISK_THRESHOLD}%)"
    fi
    
    echo "$disk_usage"
}

# Function to check active SSH sessions
check_ssh_sessions() {
    session_count=$(who | wc -l)
    log_message "Active SSH sessions: $session_count"
    
    if [ "$session_count" -gt 5 ]; then
        send_alert "High number of SSH sessions: $session_count"
    fi
}

# Function to check for failed SSH attempts
check_failed_logins() {
    # Count failed SSH attempts in last hour
    failed_attempts=$(grep "Failed password" /var/log/auth.log | grep "$(date '+%b %d %H')" | wc -l)
    
    if [ "$failed_attempts" -gt 10 ]; then
        send_alert "Multiple failed SSH attempts detected: $failed_attempts in the last hour"
    fi
}

# Main execution
main() {
    log_message "=== System Monitor Run Started ==="
    
    # Collect metrics
    cpu=$(check_cpu)
    memory=$(check_memory)
    disk=$(check_disk)
    check_ssh_sessions
    check_failed_logins
    
    # Create summary
    log_message "Summary - CPU: ${cpu}%, Memory: ${memory}%, Disk: ${disk}%"
    log_message "=== System Monitor Run Completed ==="
    echo ""  # Blank line for readability
}

# Run main function
main
