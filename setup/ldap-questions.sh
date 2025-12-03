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
# Questions related to LDAP installation type and remote LDAP configuration
#

# Ask user what type of installation they want
ask_install_type() {
    if [ -z "${INSTALL_TYPE:-}" ]; then
        if [ -z "${DEFAULT_INSTALL_TYPE:-}" ]; then
            # First time setup - ask user
            if [ -z "${NONINTERACTIVE:-}" ]; then
                local result
                result=$(dialog --clear \
                    --title "Installation Type" \
                    --menu "What type of installation do you want?" \
                    15 70 3 \
                    "full" "Full installation (Mail + Local LDAP)" \
                    "mail-only" "Mail server only (use remote LDAP)" \
                    "ldap-only" "LDAP server only" \
                    3>&1 1>&2 2>&3) || true

                if [ -z "$result" ]; then
                    # user hit ESC/cancel or empty selection
                    echo "Installation cancelled."
                    exit 1
                fi
                INSTALL_TYPE="$result"
            else
                # Non-interactive mode defaults to full
                INSTALL_TYPE="full"
            fi
        else
            INSTALL_TYPE="$DEFAULT_INSTALL_TYPE"
        fi
    fi
    export INSTALL_TYPE
}

# Ask for remote LDAP server details when INSTALL_TYPE is "mail-only"
ask_remote_ldap_details() {
    if [ "$INSTALL_TYPE" != "mail-only" ]; then
        return 0
    fi

    if [ -z "${NONINTERACTIVE:-}" ]; then
        # LDAP Server URL
        if [ -z "${LDAP_URL:-}" ]; then
            input_box "Remote LDAP Server URL" \
                "Enter the URL of the remote LDAP server.\n\nExample: ldap://ldap.example.com/ or ldaps://ldap.example.com/" \
                "${DEFAULT_LDAP_URL:-ldap://}" \
                LDAP_URL
            if [ -z "$LDAP_URL" ]; then
                echo "LDAP URL is required."
                exit 1
            fi
        fi

        # Extract host and port from URL for services that need them separately
        LDAP_SERVER=$(echo "$LDAP_URL" | sed -E 's|^ldaps?://([^:/]+).*|\1|')
        if echo "$LDAP_URL" | grep -q "^ldaps://"; then
            LDAP_SERVER_PORT="${DEFAULT_LDAP_SERVER_PORT:-636}"
            LDAP_SERVER_TLS="yes"
            LDAP_SERVER_STARTTLS="no"
        else
            LDAP_SERVER_PORT="${DEFAULT_LDAP_SERVER_PORT:-389}"
            LDAP_SERVER_TLS="no"
            # Ask about STARTTLS - handle both yes and no without error
            if [ -z "${LDAP_SERVER_STARTTLS:-}" ]; then
                # Temporarily disable errexit for yesno dialog
                set +e
                dialog --clear --title "LDAP STARTTLS" \
                    --yesno "Do you want to use STARTTLS for the LDAP connection?" 7 60
                local starttls_result=$?
                set -e
                if [ $starttls_result -eq 0 ]; then
                    LDAP_SERVER_STARTTLS="yes"
                else
                    LDAP_SERVER_STARTTLS="no"
                fi
            fi
        fi

        # LDAP Admin DN
        if [ -z "${LDAP_ADMIN_DN:-}" ]; then
            input_box "LDAP Admin DN" \
                "Enter the LDAP Admin Distinguished Name (DN).\n\nExample: cn=admin,dc=mailinabox" \
                "${DEFAULT_LDAP_ADMIN_DN:-cn=admin,dc=mailinabox}" \
                LDAP_ADMIN_DN
            if [ -z "$LDAP_ADMIN_DN" ]; then
                echo "LDAP Admin DN is required."
                exit 1
            fi
        fi

        # LDAP Admin Password
        if [ -z "${LDAP_ADMIN_PASSWORD:-}" ]; then
            input_box "LDAP Admin Password" \
                "Enter the LDAP Admin password." \
                "${DEFAULT_LDAP_ADMIN_PASSWORD:-}" \
                LDAP_ADMIN_PASSWORD
            if [ -z "$LDAP_ADMIN_PASSWORD" ]; then
                echo "LDAP Admin Password is required."
                exit 1
            fi
        fi

        # LDAP Base DN
        if [ -z "${LDAP_BASE:-}" ]; then
            input_box "LDAP Base DN" \
                "Enter the LDAP Base Distinguished Name.\n\nExample: dc=mailinabox" \
                "${DEFAULT_LDAP_BASE:-dc=mailinabox}" \
                LDAP_BASE
            if [ -z "$LDAP_BASE" ]; then
                echo "LDAP Base DN is required."
                exit 1
            fi
        fi
    else
        # Non-interactive mode - all values must be provided via environment
        if [ -z "${LDAP_URL:-}" ]; then
            echo "Error: LDAP_URL must be set for mail-only installation in non-interactive mode"
            exit 1
        fi
        if [ -z "${LDAP_ADMIN_DN:-}" ]; then
            echo "Error: LDAP_ADMIN_DN must be set for mail-only installation in non-interactive mode"
            exit 1
        fi
        if [ -z "${LDAP_ADMIN_PASSWORD:-}" ]; then
            echo "Error: LDAP_ADMIN_PASSWORD must be set for mail-only installation in non-interactive mode"
            exit 1
        fi

        LDAP_SERVER=$(echo "$LDAP_URL" | sed -E 's|^ldaps?://([^:/]+).*|\1|')
        if echo "$LDAP_URL" | grep -q "^ldaps://"; then
            LDAP_SERVER_PORT="${LDAP_SERVER_PORT:-636}"
            LDAP_SERVER_TLS="${LDAP_SERVER_TLS:-yes}"
            LDAP_SERVER_STARTTLS="${LDAP_SERVER_STARTTLS:-no}"
        else
            LDAP_SERVER_PORT="${LDAP_SERVER_PORT:-389}"
            LDAP_SERVER_TLS="${LDAP_SERVER_TLS:-no}"
            LDAP_SERVER_STARTTLS="${LDAP_SERVER_STARTTLS:-no}"
        fi
    fi

    # Set derived LDAP configuration values
    LDAP_BASE="${LDAP_BASE:-dc=mailinabox}"
    LDAP_SERVICES_BASE="${LDAP_SERVICES_BASE:-ou=Services,$LDAP_BASE}"
    LDAP_CONFIG_BASE="${LDAP_CONFIG_BASE:-ou=Config,$LDAP_BASE}"
    LDAP_DOMAINS_BASE="${LDAP_DOMAINS_BASE:-ou=domains,$LDAP_CONFIG_BASE}"
    LDAP_PERMITTED_SENDERS_BASE="${LDAP_PERMITTED_SENDERS_BASE:-ou=permitted-senders,$LDAP_CONFIG_BASE}"
    LDAP_USERS_BASE="${LDAP_USERS_BASE:-ou=Users,$LDAP_BASE}"
    LDAP_ALIASES_BASE="${LDAP_ALIASES_BASE:-ou=aliases,$LDAP_USERS_BASE}"

    export LDAP_URL LDAP_SERVER LDAP_SERVER_PORT LDAP_SERVER_TLS LDAP_SERVER_STARTTLS
    export LDAP_ADMIN_DN LDAP_ADMIN_PASSWORD LDAP_BASE
    export LDAP_SERVICES_BASE LDAP_CONFIG_BASE LDAP_DOMAINS_BASE
    export LDAP_PERMITTED_SENDERS_BASE LDAP_USERS_BASE LDAP_ALIASES_BASE
}

# Ask for service account passwords when using remote LDAP
ask_service_account_passwords() {
    if [ "$INSTALL_TYPE" != "mail-only" ]; then
        return 0
    fi

    # These are the service account DNs and passwords needed by mail services
    local services=("DOVECOT" "POSTFIX" "WEBMAIL" "MANAGEMENT" "NEXTCLOUD")

    for svc in "${services[@]}"; do
        local dn_var="LDAP_${svc}_DN"
        local pw_var="LDAP_${svc}_PASSWORD"
        local cn=$(echo "$svc" | tr '[:upper:]' '[:lower:]')

        # Set default DN
        eval "${dn_var}=\"\${${dn_var}:-cn=$cn,\$LDAP_SERVICES_BASE}\""

        if [ -z "${NONINTERACTIVE:-}" ]; then
            # Ask for password if not set
            eval "current_pw=\"\${${pw_var}:-}\""
            if [ -z "$current_pw" ]; then
                input_box "LDAP ${svc} Service Account Password" \
                    "Enter the password for the ${svc} service account.\n\nDN: $(eval echo \"\$${dn_var}\")\n\nPassword:" \
                    "${current_pw}" \
                    "$pw_var"
                eval "current_pw=\"\${${pw_var}:-}\""
                if [ -z "$current_pw" ]; then
                    exit
                fi
            fi
        else
            eval "current_pw=\"\${${pw_var}:-}\""
            if [ -z "$current_pw" ]; then
                echo "Error: ${pw_var} must be set for mail-only installation in non-interactive mode"
                exit 1
            fi
        fi

        export "${dn_var}" "${pw_var}"
    done
}
