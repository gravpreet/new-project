#!/bin/bash
# Sourced by new-project and check-secrets. Works out whose identity commits should use.
# There is no built-in default: each person sets their own GitHub no-reply email once.
#   1. NEW_PROJECT_EMAIL, if it is set
#   2. otherwise the first line of ~/.config/new-project/identity (written by new-project --setup)
# The username is read from the email, unless NEW_PROJECT_OWNER says otherwise.

IDENTITY_FILE="${NEW_PROJECT_IDENTITY:-$HOME/.config/new-project/identity}"
EMAIL=""
OWNER=""

# Accepts 12345678+username@users.noreply.github.com and the older username@users.noreply.github.com.
valid_email() {
  local re='^([0-9]+[+])?[A-Za-z0-9][A-Za-z0-9-]*@users[.]noreply[.]github[.]com$'
  [[ "$1" =~ $re ]]
}

email_help() {
  cat >&2 <<'HELP'
Use your GitHub no-reply email. It looks like 12345678+your-username@users.noreply.github.com
and is shown at https://github.com/settings/emails, under "Keep my email addresses private".
HELP
}

# Sets EMAIL and OWNER. Returns 1 if nobody has set an identity, 2 if the one set can't be used.
load_identity() {
  EMAIL="${NEW_PROJECT_EMAIL:-}"
  if [ -z "$EMAIL" ] && [ -f "$IDENTITY_FILE" ]; then
    IFS= read -r EMAIL <"$IDENTITY_FILE" || true
  fi
  [ -n "$EMAIL" ] || return 1
  if ! valid_email "$EMAIL"; then
    echo "'$EMAIL' is not a GitHub no-reply email, so it could expose you in public commits." >&2
    email_help
    return 2
  fi
  OWNER="${EMAIL%@*}"
  OWNER="${NEW_PROJECT_OWNER:-${OWNER#*+}}"
}

# Asks for the email and saves it.
setup_identity() {
  local answer=""
  email_help
  printf 'Your GitHub no-reply email: ' >&2
  IFS= read -r answer || true
  if ! valid_email "$answer"; then
    echo "That is not a GitHub no-reply email. Nothing was saved." >&2
    return 1
  fi
  mkdir -p "$(dirname "$IDENTITY_FILE")"
  printf '%s\n' "$answer" >"$IDENTITY_FILE"
  echo "Saved to $IDENTITY_FILE" >&2
}
