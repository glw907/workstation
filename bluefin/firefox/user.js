// Installed by bootstrap.sh setup_firefox on a host whose image owns Firefox's system config
// (Dakota), where no policies are installed. Firefox applies this file at every start.
// Proton Pass holds the passwords, so Firefox's own password manager is off.
user_pref("signon.rememberSignons", false);
user_pref("signon.autofillForms", false);
user_pref("signon.generation.enabled", false);
