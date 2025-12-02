# Split Installation Guide

Mail-in-a-Box LDAP supports splitting the installation between two servers:
1. **LDAP Server**: Manages user accounts and authentication data
2. **Mail Server**: Handles email delivery, webmail, and other mail services

This architecture is useful for:
- Centralizing user management across multiple mail servers
- Improving security by isolating the directory service
- Scaling mail services independently from directory services

## Prerequisites

- Two Ubuntu 22.04 servers with fresh installations
- Both servers should have public IP addresses
- DNS records configured for both servers
- Network connectivity between the two servers

## Installation Overview

### Step 1: Install the LDAP Server First

On the LDAP server:

```bash
curl -s https://mailinabox.email/setup.sh | sudo bash
```

When prompted for installation type, select: **LDAP Server only**

After installation, the script will display:
- LDAP connection URLs
- Admin credentials
- Service account credentials for the mail server

Save this information! You'll need it for the mail server setup.

You can view this information again at any time by running:
```bash
sudo miab-ldap-info
```

The configuration is also saved to:
```
/home/user-data/ldap/mail-server-config.env
```

### Step 2: Install the Mail Server

On the mail server:

```bash
curl -s https://mailinabox.email/setup.sh | sudo bash
```

When prompted for installation type, select: **Mail server only (use remote LDAP)**

You'll be asked for:
- LDAP server URL (e.g., `ldap://ldap.example.com/` or `ldaps://ldap.example.com/`)
- LDAP Admin DN and password
- Service account passwords (for Dovecot, Postfix, Webmail, Management, Nextcloud)

Enter the values from Step 1.

## Non-Interactive Installation

### LDAP Server

```bash
export NONINTERACTIVE=1
export INSTALL_TYPE=ldap-only
export PRIMARY_HOSTNAME=ldap.example.com
export PUBLIC_IP=auto
curl -s https://mailinabox.email/setup.sh | sudo bash
```

### Mail Server

```bash
export NONINTERACTIVE=1
export INSTALL_TYPE=mail-only
export PRIMARY_HOSTNAME=mail.example.com
export PUBLIC_IP=auto

# LDAP Connection
export LDAP_URL=ldap://ldap.example.com/
export LDAP_ADMIN_DN=cn=admin,dc=mailinabox
export LDAP_ADMIN_PASSWORD=your_admin_password

# Service Accounts
export LDAP_DOVECOT_PASSWORD=your_dovecot_password
export LDAP_POSTFIX_PASSWORD=your_postfix_password
export LDAP_WEBMAIL_PASSWORD=your_webmail_password
export LDAP_MANAGEMENT_PASSWORD=your_management_password
export LDAP_NEXTCLOUD_PASSWORD=your_nextcloud_password

curl -s https://mailinabox.email/setup.sh | sudo bash
```

## Security Considerations

### Firewall Rules

The LDAP server opens ports 389 (LDAP) and 636 (LDAPS). In production, you should:

1. Restrict LDAP access to only the mail server's IP:
   ```bash
   sudo ufw delete allow 389/tcp
   sudo ufw delete allow 636/tcp
   sudo ufw allow from MAIL_SERVER_IP to any port 389 proto tcp
   sudo ufw allow from MAIL_SERVER_IP to any port 636 proto tcp
   ```

2. Use LDAPS (port 636) instead of LDAP (port 389) for encrypted connections

### TLS/SSL

For production use, configure LDAPS:
- The LDAP server uses the same SSL certificate as the web server
- When setting up the mail server, use `ldaps://` instead of `ldap://`
- Set `LDAP_SERVER_TLS=yes` and `LDAP_SERVER_STARTTLS=no`

## Managing Users

With a split installation, user management is done through the LDAP server:

1. Access the control panel at: `https://ldap-server.example.com/admin`
2. Users created here will be available on all connected mail servers

The mail server's control panel will show user status but modifications should be made on the LDAP server.

## Troubleshooting

### Testing LDAP Connection

From the mail server, test the connection:
```bash
ldapsearch -x -H ldap://ldap.example.com/ -D "cn=admin,dc=mailinabox" -w "password" -b "dc=mailinabox" "(objectClass=*)"
```

### Checking Service Status

On LDAP server:
```bash
sudo systemctl status slapd
```

On mail server:
```bash
sudo systemctl status postfix dovecot
```

### Common Issues

1. **Connection refused**: Check firewall rules on LDAP server
2. **Invalid credentials**: Verify passwords in `/home/user-data/ldap/miab_ldap.conf`
3. **TLS errors**: Ensure certificates are valid and trusted

## Full Installation (Default)

For a traditional single-server setup with local LDAP, select **Full installation** when prompted, or:

```bash
export INSTALL_TYPE=full
curl -s https://mailinabox.email/setup.sh | sudo bash
```
