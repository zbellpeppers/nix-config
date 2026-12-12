"""Fish-style autosuggestions: history first, xonsh completion engine fallback.

xonsh's built-in gray suggestion is history-only (prompt_toolkit's
``AutoSuggestFromHistory``). This xontrib keeps that behavior and, when
history has nothing to offer, falls back to xonsh's own completion engine —
so ``cd D`` suggests ``Desktop/`` without a prior ``cd Desktop`` in history.
Accept with the right arrow key, same as the built-in suggestion.
"""

from xonsh.built_ins import XSH
from xonsh.shells.ptk_shell.completer import unquote

from prompt_toolkit.auto_suggest import AutoSuggest, Suggestion
from prompt_toolkit.eventloop import run_in_executor_with_context


class EngineAutoSuggest(AutoSuggest):
    """History-backed suggestion with a completion-engine fallback."""

    def get_suggestion(self, buffer, document):
        text = document.text.rsplit("\n", 1)[-1]
        if not text.strip():
            return None
        # History first — same semantics as AutoSuggestFromHistory, except an
        # exact match falls through to the engine instead of an empty hint.
        try:
            for string in reversed(list(buffer.history.get_strings())):
                for line in reversed(string.splitlines()):
                    if line.startswith(text) and line != text:
                        return Suggestion(line[len(text):])
        except Exception:
            pass
        return self._engine_suggestion(text)

    async def get_suggestion_async(self, buff, document):
        return await run_in_executor_with_context(
            lambda: self.get_suggestion(buff, document)
        )

    @staticmethod
    def _engine_suggestion(text):
        """Best completion-engine match for the last word of ``text``."""
        try:
            shell = XSH.shell
            ptk_completer = getattr(shell, "pt_completer", None)
            if ptk_completer is None or ptk_completer.completer is None:
                return None
            # complete_line() builds the completion context for a cursor at
            # end-of-line; bare complete() without one returns nothing.
            completions, _plen = ptk_completer.completer.complete_line(text)
            space = text.rfind(" ")
            prefix = text[space + 1:]
            if not prefix:
                return None
            for comp in completions:
                full = unquote(comp)
                if full.startswith(prefix) and len(full) > len(prefix):
                    return Suggestion(full[len(prefix):])
        except Exception:
            return None
        return None


_ORIG = None


def _load_xontrib_(**_):
    """Swap the ptk shell's history-only suggester for EngineAutoSuggest."""
    global _ORIG
    import xonsh.shells.ptk_shell as ptk_shell_mod
    import xonsh.shells.ptk_shell.completer as ptk_completer_mod

    if _ORIG is None:
        _ORIG = (
            ptk_shell_mod.AutoSuggestFromHistory,
            ptk_completer_mod.AutoSuggestFromHistory,
        )
    # cmdloop() and PromptToolkitCompleter resolve these module globals at
    # call time, so patching the names covers new shells and live ones.
    ptk_shell_mod.AutoSuggestFromHistory = EngineAutoSuggest
    ptk_completer_mod.AutoSuggestFromHistory = EngineAutoSuggest
    shell = XSH.shell
    if shell is not None:
        ptk = getattr(shell, "pt_completer", None)
        if ptk is not None:
            ptk.hist_suggester = EngineAutoSuggest()


def _unload_xontrib_(**_):
    global _ORIG
    if _ORIG is None:
        return
    import xonsh.shells.ptk_shell as ptk_shell_mod
    import xonsh.shells.ptk_shell.completer as ptk_completer_mod

    (
        ptk_shell_mod.AutoSuggestFromHistory,
        ptk_completer_mod.AutoSuggestFromHistory,
    ) = _ORIG
    shell = XSH.shell
    if shell is not None:
        ptk = getattr(shell, "pt_completer", None)
        if ptk is not None:
            ptk.hist_suggester = _ORIG[1]()
    _ORIG = None