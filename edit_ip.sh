#!/bin/bash

# --- Function to prompt for required input ---
prompt_required() {
  local var_name=$1
  local prompt_msg=$2
  local input=""

  while [ -z "$input" ]; do
    read -p "$prompt_msg" input
    if [ -z "$input" ]; then
      echo "❗ Input is required. Please try again."
    fi
  done

  eval "$var_name='$input'"
}

# --- Prompt for required inputs ---
prompt_required INTERFACE "Enter the interface name (e.g., enp6s0): "
prompt_required ADDRESS "Enter the static IP address/subnet (e.g., 10.77.2.150/24): "
prompt_required GATEWAY "Enter the gateway address (e.g., 10.77.2.1): "
prompt_required DNS1 "Enter the primary DNS address (e.g., 8.8.8.8): "

# --- Optional input ---
read -p "Secondary DNS (press Enter to skip): " DNS2

# --- Choose or create Netplan file ---
NETPLAN_FILE=$(ls /etc/netplan/01*.yaml 2>/dev/null | head -n 1)

if [ -z "$NETPLAN_FILE" ]; then
    NETPLAN_FILE="/etc/netplan/01.netcfg.yaml"
    echo "📄 No Netplan configuration file found. Creating a new one: $NETPLAN_FILE"
    sudo touch "$NETPLAN_FILE"
else
    echo "📝 Editing existing Netplan file: $NETPLAN_FILE"
    # --- Backup ---
    sudo cp "$NETPLAN_FILE" "$NETPLAN_FILE.bak"
    echo "🛡️ Backup created: $NETPLAN_FILE.bak"
fi

# --- Write YAML configuration (using sudo tee) ---
{
  echo "network:"
  echo "  version: 2"
  echo "  renderer: networkd"
  echo "  ethernets:"
  echo "    $INTERFACE:"
  echo "      dhcp4: no"
  echo "      addresses:"
  echo "        - $ADDRESS"
  echo "      routes:"
  echo "        - to: default"
  echo "          via: $GATEWAY"
  echo "      nameservers:"
  echo "        addresses:"
  echo "          - $DNS1"
  if [ -n "$DNS2" ]; then
    echo "          - $DNS2"
  fi
} | sudo tee "$NETPLAN_FILE" > /dev/null

# --- Set file permissions ---
sudo chmod 600 "$NETPLAN_FILE"
echo "🔒 File permissions set to 600."

# --- Apply Netplan configuration ---
echo "🚀 Applying Netplan changes..."
sudo netplan apply

if [ $? -eq 0 ]; then
    echo "✅ Netplan configuration applied successfully."
else
    echo "⚠️ An error occurred while applying Netplan. You can restore from the backup: $NETPLAN_FILE.bak"
fi

