import subprocess, os, socket
# Configuration file for jupyterhub.

c = get_config()  #noqa

# External-facing port
c.JupyterHub.port = 9999
_hostname = socket.gethostname().split('.')[0]
if _hostname in ('exao1', 'exao2', 'exao3'):
    # On the instrument computers, nginx on exao1 proxies each hub under
    # /hub/<hostname>/, and the hub has to generate URLs with that prefix
    c.JupyterHub.base_url = f'/hub/{_hostname}/'
## Number of days for a login cookie to be valid.
#          Default is two weeks.
#  Default: 14
c.JupyterHub.cookie_max_age_days = 28
# Where to store cookie secret (has to be r/w for it to autogenerate)
c.JupyterHub.cookie_secret_file = '/var/lib/jupyterhub/jupyterhub_cookie_secret'
# JupyterHub launched by SystemD gets read-only view of /etc/jupyterhub,
# requiring configuration of PID file location.
c.ConfigurableHTTPProxy.pid_file = '/run/jupyterhub/jupyterhub-proxy.pid'
# SystemD unit ensures creation of this dir for persistent state
c.JupyterHub.db_url = 'sqlite:////var/lib/jupyterhub/jupyterhub.sqlite'
# "Due to longstanding problems in the session lifecycle, this is now disabled by default"
# ok well
c.PAMAuthenticator.open_sessions = True
# Only specified users may log in to JupyterHub
c.PAMAuthenticator.allowed_groups = {'jupyterhub', 'xwcl-admin'}
# Which groups should get admin access
c.PAMAuthenticator.admin_groups = {'wheel', 'xwcl-admin'}
## Path to the notebook directory for the single-user server.
c.Spawner.notebook_dir = '/home/{username}'

def user_setup(spawner):
    username = spawner.user.name
    script = "/etc/profile.d/init_users_data_dir.sh"
    cmd = ["sudo", "-u", username, script]
    print('Running', ' '.join(cmd))
    subprocess.check_call(cmd)

c.Spawner.pre_spawn_hook = user_setup
