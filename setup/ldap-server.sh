#!/bin/bash
#####
##### This file is part of Mail-in-a-Box-LDAP which is released under the
##### terms of the GNU Affero General Public License as published by the
##### Free Software Foundation, either version 3 of the License, or (at
##### your option) any later version. See file LICENSE or go to
##### https://github.com/downtownallday/mailinabox-ldap for full license
##### details.
#####

#
# LDAP Server Standalone Configuration
# ------------------------------------
# This script configures the LDAP server to accept remote connections
# from mail servers. It's used for ldap-only installations.
#

source setup/functions.sh
source /etc/mailinabox.conf

echo "Configuring LDAP server for remote access..."

# The main ldap.sh script has already been run at this point
# We need to:
# 1. Configure slapd to listen on network interfaces (not just localhost)
# 2. Configure firewall to allow LDAP connections
# 3. Output the connection details for the mail server

# Get LDAP variables
source "$STORAGE_ROOT/ldap/miab_ldap.conf"

# Update slapd to listen on all interfaces for LDAP and LDAPS
# The ldap.sh script configured it for localhost only
tools/editconf.py /etc/default/slapd \
    "SLAPD_SERVICES=\"ldap:/// ldaps:/// ldapi:///\""

# Restart slapd to apply changes
restart_service slapd

# Configure UFW firewall to allow LDAP connections
if command -v ufw &> /dev/null; then
    echo "Configuring firewall for LDAP access..."
    # Allow LDAP (389) and LDAPS (636) from anywhere
    # In production, you should restrict this to specific IPs
    ufw allow 389/tcp comment 'LDAP' > /dev/null 2>&1 || true
    ufw allow 636/tcp comment 'LDAPS' > /dev/null 2>&1 || true
fi

# Create a script to display connection info
cat > /usr/local/bin/miab-ldap-info << 'SCRIPT'
#!/bin/bash
source /etc/mailinabox.conf
source "$STORAGE_ROOT/ldap/miab_ldap.conf"

echo ""
echo "=========================================="
echo "LDAP Server Connection Information"
echo "=========================================="
echo ""
echo "Server URLs:"
echo "  LDAP:  ldap://$PRIMARY_HOSTNAME:389/"
echo "  LDAPS: ldaps://$PRIMARY_HOSTNAME:636/"
echo ""
echo "Base Configuration:"
echo "  Base DN:              $LDAP_BASE"
echo "  Users Base:           $LDAP_USERS_BASE"
echo "  Aliases Base:         $LDAP_ALIASES_BASE"
echo "  Config Base:          $LDAP_CONFIG_BASE"
echo "  Domains Base:         $LDAP_DOMAINS_BASE"
echo "  Services Base:        $LDAP_SERVICES_BASE"
echo ""
echo "Admin Account:"
echo "  Admin DN:             $LDAP_ADMIN_DN"
echo "  Admin Password:       (see $STORAGE_ROOT/ldap/miab_ldap.conf)"
echo ""
echo "Service Accounts (for mail server configuration):"
echo ""
echo "  Dovecot:"
echo "    DN:       $LDAP_DOVECOT_DN"
echo "    Password: $LDAP_DOVECOT_PASSWORD"
echo ""
echo "  Postfix:"
echo "    DN:       $LDAP_POSTFIX_DN"
echo "    Password: $LDAP_POSTFIX_PASSWORD"
echo ""
echo "  Webmail:"
echo "    DN:       $LDAP_WEBMAIL_DN"
echo "    Password: $LDAP_WEBMAIL_PASSWORD"
echo ""
echo "  Management:"
echo "    DN:       $LDAP_MANAGEMENT_DN"
echo "    Password: $LDAP_MANAGEMENT_PASSWORD"
echo ""
echo "  Nextcloud:"
echo "    DN:       $LDAP_NEXTCLOUD_DN"
echo "    Password: $LDAP_NEXTCLOUD_PASSWORD"
echo ""
echo "=========================================="
echo ""
SCRIPT

# Make script source the correct variables
sed -i "s|\$PRIMARY_HOSTNAME|$PRIMARY_HOSTNAME|g" /usr/local/bin/miab-ldap-info
chmod +x /usr/local/bin/miab-ldap-info

# Create a configuration export file for mail servers
EXPORT_FILE="$STORAGE_ROOT/ldap/mail-server-config.env"
cat > "$EXPORT_FILE" << EOF
# Mail-in-a-Box LDAP Configuration for Remote Mail Servers
# Copy these values to your mail server during setup
# Generated: $(date)
#
# IMPORTANT: Keep this file secure! It contains passwords.

# LDAP Connection
export LDAP_URL="ldap://$PRIMARY_HOSTNAME:389/"
export LDAP_SERVER="$PRIMARY_HOSTNAME"
export LDAP_SERVER_PORT="389"
export LDAP_SERVER_TLS="no"
export LDAP_SERVER_STARTTLS="yes"

# For LDAPS (recommended for production):
# export LDAP_URL="ldaps://$PRIMARY_HOSTNAME:636/"
# export LDAP_SERVER_PORT="636"
# export LDAP_SERVER_TLS="yes"
# export LDAP_SERVER_STARTTLS="no"

# Base Configuration
export LDAP_BASE="$LDAP_BASE"
export LDAP_USERS_BASE="$LDAP_USERS_BASE"
export LDAP_ALIASES_BASE="$LDAP_ALIASES_BASE"
export LDAP_CONFIG_BASE="$LDAP_CONFIG_BASE"
export LDAP_DOMAINS_BASE="$LDAP_DOMAINS_BASE"
export LDAP_PERMITTED_SENDERS_BASE="$LDAP_PERMITTED_SENDERS_BASE"
export LDAP_SERVICES_BASE="$LDAP_SERVICES_BASE"

# Admin Account
export LDAP_ADMIN_DN="$LDAP_ADMIN_DN"
export LDAP_ADMIN_PASSWORD="$LDAP_ADMIN_PASSWORD"

# Service Accounts
export LDAP_DOVECOT_DN="$LDAP_DOVECOT_DN"
export LDAP_DOVECOT_PASSWORD="$LDAP_DOVECOT_PASSWORD"

export LDAP_POSTFIX_DN="$LDAP_POSTFIX_DN"
export LDAP_POSTFIX_PASSWORD="$LDAP_POSTFIX_PASSWORD"

export LDAP_WEBMAIL_DN="$LDAP_WEBMAIL_DN"
export LDAP_WEBMAIL_PASSWORD="$LDAP_WEBMAIL_PASSWORD"

export LDAP_MANAGEMENT_DN="$LDAP_MANAGEMENT_DN"
export LDAP_MANAGEMENT_PASSWORD="$LDAP_MANAGEMENT_PASSWORD"

export LDAP_NEXTCLOUD_DN="$LDAP_NEXTCLOUD_DN"
export LDAP_NEXTCLOUD_PASSWORD="$LDAP_NEXTCLOUD_PASSWORD"
EOF

chmod 600 "$EXPORT_FILE"

echo ""
echo "LDAP server configured for remote access."
echo ""
echo "To view connection information, run:"
echo "  sudo miab-ldap-info"
echo ""
echo "Configuration for mail servers has been saved to:"
echo "  $EXPORT_FILE"
echo ""
