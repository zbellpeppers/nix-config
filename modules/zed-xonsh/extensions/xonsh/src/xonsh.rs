use zed_extension_api::{self as zed, settings::LspSettings, serde_json, LanguageServerId, Result};

struct XonshExtension {}

const LANGUAGE_SERVER_ID: &str = "xonsh-lsp";
const LANGUAGE_SERVER_NAME: &str = "xonsh-lsp";

impl zed::Extension for XonshExtension {
    fn new() -> Self {
        Self {}
    }

    fn language_server_command(
        &mut self,
        language_server_id: &LanguageServerId,
        worktree: &zed::Worktree,
    ) -> Result<zed::Command> {
        if language_server_id.as_ref() != LANGUAGE_SERVER_ID {
            return Err(format!("unknown language server: {language_server_id}"));
        }

        let bin = self.language_server_binary(worktree)?;

        Ok(zed::Command {
            command: bin.path,
            args: bin.args.unwrap_or_default(),
            env: worktree.shell_env(),
        })
    }

    fn language_server_workspace_configuration(
        &mut self,
        language_server_id: &LanguageServerId,
        worktree: &zed::Worktree,
    ) -> Result<Option<serde_json::Value>> {
        let settings = LspSettings::for_worktree(language_server_id.as_ref(), worktree)
            .ok()
            .and_then(|lsp_settings| lsp_settings.settings.clone())
            .unwrap_or_default();

        let mut map = serde_json::Map::new();
        map.insert(language_server_id.to_string(), settings);
        Ok(Some(serde_json::json!(map)))
    }
}

impl XonshExtension {
    fn language_server_binary(&self, worktree: &zed::Worktree) -> Result<XonshBinary> {
        let binary_settings = LspSettings::for_worktree(LANGUAGE_SERVER_NAME, worktree)
            .ok()
            .and_then(|lsp_settings| lsp_settings.binary);
        let binary_args = binary_settings
            .as_ref()
            .and_then(|binary_settings| binary_settings.arguments.clone());

        if let Some(path) = binary_settings.and_then(|binary_settings| binary_settings.path) {
            return Ok(XonshBinary {
                path,
                args: binary_args,
            });
        }

        if let Some(path) = worktree.which("xonsh-lsp") {
            return Ok(XonshBinary {
                path,
                args: binary_args,
            });
        }

        Err("xonsh-lsp must be installed manually. Install it or specify the 'binary' path to it via local settings.".to_string())
    }
}

struct XonshBinary {
    path: String,
    args: Option<Vec<String>>,
}

zed::register_extension!(XonshExtension);
