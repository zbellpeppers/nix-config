import os
import shutil
import re

xontrib load vox
xontrib load jedi
xontrib load direnv
xontrib load engine_autosuggest

def get_os_id():
	with open('/etc/os-release') as file:
		for lines in file:
			if lines.startswith('ID='):
				os_id = lines.removeprefix("ID=")
				return os_id.strip().strip('"')

$OS = get_os_id()

execx($(starship init xonsh))

def _extract(args):
	if not args:
		print("Please enter the name of a file")
		return

	filename = args[0]
	filename_lower = filename.lower()

	if not os.path.exists(filename):
		print("Error: File does not exist")
		return

	if filename_lower.endswith((".tar.bz2", ".tbz2")):
		tar xjf @(filename)
	elif filename_lower.endswith(('.tar.gz', '.tgz')):
		tar xzf @(filename)
	elif filename_lower.endswith('.rar'):
		unrar x @(filename)
	elif filename_lower.endswith('.gz'):
		gunzip @(filename)
	elif filename_lower.endswith('.tar'):
		tar xf @(filename)
	elif filename_lower.endswith('.zip'):
		unzip @(filename)
	elif filename_lower.endswith('.7z'):
		7z x @(filename)
	else:
		print("This file was not able to be extracted")
		return
aliases['extract'] = _extract

def _checkport(args):
	port = str(args[0])
	has_ss = bool(shutil.which("ss"))
	if not has_ss and not has_lsof:
		print("Please install ss or lsof to use this function")
		return
	port_map = $(ss -tuln)
	port_unused = True
	for lines in port_map.splitlines():
		if re.search(f":{port}", lines):
			port_unused = False
	if port_unused:
		print(f'Port {port} is free to use!')
	else:
		print(f'Port {port} is TAKEN')
aliases['checkport'] = _checkport

## Xonsh settings
$COMMANDS_CACHE_SAVE_INTERMEDIATE = True
$XONSH_HISTORY_SIZE = (50000, 'commands')
$XONSH_HISTORY_MATCH_ANYWHERE = True
$UPDATE_OS_ENVIRON = True
$XONSH_BUILTINS_TO_CMD = True
$XONSH_COLOR_STYLE = 'one-dark'
$COMPLETIONS_CONFIRM = True # Selecting a tab completion won't execute
$AUTO_CD = True # Typing directory name will cd to it
$AUTO_SUGGEST_IN_COMPLETIONS = True
$XONSH_AUTOPAIR = True
$HISTCONTROL = {"ignoredups"}
$XONSH_SHOW_TRACEBACK = True
$XONSH_HISTORY_BACKEND = 'sqlite'

# Jedi settings
$XONTRIB_JEDI_FUZZY = True
$XONTRIB_JEDI_CASE_SENSITIVE = True

## Enviorment
$EDITOR = "hx"
$VISUAL = "zeditor"
for path in [
	"/home/zachary/.local/bin",
	"/home/zachary/go/bin",
	"/home/zachary/.cargo/bin"
]:
	$PATH.append(path)

## Aliases
source ~/.config/xonsh/aliases.xsh

## LEAVE AT THE END OF CONFIG FILE
execx($(zoxide init xonsh), 'exec', __xonsh__.ctx, filename='zoxide')
