# OpenClaw config reference (`programs.openclaw.config`)

Complete option tree for the `programs.openclaw.config` attrset, parsed from nix-openclaw's generated schema.

- **Source:** `nix/generated/openclaw-config-options.nix` in [openclaw/nix-openclaw](https://github.com/openclaw/nix-openclaw) (king pins `v2026.12.8`, rev `732a5ca9`).
- **Schema rev:** generated from upstream OpenClaw schema at rev `d62c5728597f6dd708ac856b25befb3f62b1fca1` (matches the gateway build). Do not hand-edit the generated file; regenerate with `nix/scripts/generate-config-options.ts`.
- **Consumption:** typed as a Nix submodule of `programs.openclaw.config` (see `nix/modules/home-manager/openclaw/lib.nix` → `generatedConfigOptions`). Everything below is settable inside `programs.openclaw.config = { ... }` in `home-manager/king/openclaw/default.nix` and rendered to `~/.openclaw/openclaw.json` at activation.
- **Conventions:** `*` in a path marks a dynamic-key map (`attrsOf` submodule) — use the key you want, e.g. `agents.entries.main.cwd`, `plugins.entries.rtk-rewrite.enabled`. Types are rendered from the generator's `t.*` constructors; `X | null` means the generator wraps the field in `nullOr`. Defaults shown are the schema's; most fields default to `null` (unset — runtime/upstream default applies).

**2280 option paths** across 48 top-level sections.

## Sections

- [$schema](#$schema)
- [accessGroups](#accessgroups)
- [acp](#acp)
- [agents](#agents)
- [approvals](#approvals)
- [attachments](#attachments)
- [auth](#auth)
- [bindings](#bindings)
- [broadcast](#broadcast)
- [browser](#browser)
- [channels](#channels)
- [cloudWorkers](#cloudworkers)
- [commands](#commands)
- [cron](#cron)
- [database](#database)
- [desktop](#desktop)
- [diagnostics](#diagnostics)
- [discovery](#discovery)
- [env](#env)
- [gateway](#gateway)
- [hooks](#hooks)
- [logging](#logging)
- [mcp](#mcp)
- [memory](#memory)
- [messages](#messages)
- [meta](#meta)
- [models](#models)
- [nodeHost](#nodehost)
- [plugins](#plugins)
- [proxy](#proxy)
- [repositoryBranchPrefix](#repositorybranchprefix)
- [secrets](#secrets)
- [security](#security)
- [session](#session)
- [skills](#skills)
- [storage](#storage)
- [surfaces](#surfaces)
- [talk](#talk)
- [telemetry](#telemetry)
- [tools](#tools)
- [transcripts](#transcripts)
- [tts](#tts)
- [ui](#ui)
- [update](#update)
- [wizard](#wizard)
- [worktreeAcceleration](#worktreeacceleration)
- [worktreeMaxCount](#worktreemaxcount)
- [worktreeRoot](#worktreeroot)


## $schema

| Option | Type | Default |
| --- | --- | --- |
| `$schema` | string \| null | null |

## accessGroups

| Option | Type | Default |
| --- | --- | --- |
| `accessGroups` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `accessGroups.*.type` | enum: discord.channelAudience \| message.senders | null |
| `accessGroups.*.channelId` | string \| null | null |
| `accessGroups.*.guildId` | string \| null | null |
| `accessGroups.*.members` | map of list of string \| null | null |
| `accessGroups.*.membership` | enum: canViewChannel \| null | null |

## acp

| Option | Type | Default |
| --- | --- | --- |
| `acp` | object \| null | null |
| `acp.allowedAgents` | list of string \| null | null |
| `acp.backend` | string \| null | null |
| `acp.defaultAgent` | string \| null | null |
| `acp.dispatch` | object \| null | null |
| `acp.dispatch.enabled` | boolean \| null | null |
| `acp.enabled` | boolean \| null | null |
| `acp.fallbacks` | list of string \| null | null |
| `acp.runtime` | object \| null | null |
| `acp.runtime.installCommand` | string \| null | null |
| `acp.stream` | object \| null | null |
| `acp.stream.deliveryMode` | enum: live \| enum: final_only \| null | null |
| `acp.stream.repeatSuppression` | boolean \| null | null |
| `acp.stream.tagVisibility` | map of boolean \| null | null |

## agents

| Option | Type | Default |
| --- | --- | --- |
| `agents` | object \| null | null |
| `agents.defaults` | object \| null | null |
| `agents.defaults.authInheritance` | object \| null | null |
| `agents.defaults.authInheritance.agentId` | string \| null | null |
| `agents.defaults.blockStreamingBreak` | enum: text_end \| enum: message_end \| null | null |
| `agents.defaults.blockStreamingChunk` | object \| null | null |
| `agents.defaults.blockStreamingChunk.breakPreference` | enum: paragraph \| enum: newline \| enum: sentence \| null | null |
| `agents.defaults.blockStreamingChunk.maxChars` | integer \| null | null |
| `agents.defaults.blockStreamingChunk.minChars` | integer \| null | null |
| `agents.defaults.blockStreamingCoalesce` | object \| null | null |
| `agents.defaults.blockStreamingCoalesce.idleMs` | integer \| null | null |
| `agents.defaults.blockStreamingCoalesce.maxChars` | integer \| null | null |
| `agents.defaults.blockStreamingCoalesce.minChars` | integer \| null | null |
| `agents.defaults.blockStreamingDefault` | enum: off \| enum: on \| null | null |
| `agents.defaults.bootstrapMaxChars` | integer \| null | null |
| `agents.defaults.bootstrapTotalMaxChars` | integer \| null | null |
| `agents.defaults.compaction` | object \| null | null |
| `agents.defaults.compaction.enabled` | boolean \| null | null |
| `agents.defaults.compaction.identifierPolicy` | enum: strict \| enum: off \| null | null |
| `agents.defaults.compaction.keepRecentTokens` | integer \| null | null |
| `agents.defaults.compaction.maxActiveTranscriptBytes` | integer \| string \| null | null |
| `agents.defaults.compaction.maxSummaryChars` | integer \| null | null |
| `agents.defaults.compaction.memoryFlush` | object \| null | null |
| `agents.defaults.compaction.memoryFlush.enabled` | boolean \| null | null |
| `agents.defaults.compaction.memoryFlush.forceFlushTranscriptBytes` | integer \| string \| null | null |
| `agents.defaults.compaction.memoryFlush.softThresholdTokens` | integer \| null | null |
| `agents.defaults.compaction.midTurnPrecheck` | object \| null | null |
| `agents.defaults.compaction.midTurnPrecheck.enabled` | boolean \| null | null |
| `agents.defaults.compaction.mode` | enum: default \| enum: safeguard \| null | null |
| `agents.defaults.compaction.model` | string \| null | null |
| `agents.defaults.compaction.notifyUser` | boolean \| null | null |
| `agents.defaults.compaction.postCompactionSections` | list of string \| null | null |
| `agents.defaults.compaction.postIndexSync` | enum: off \| async \| await \| null | null |
| `agents.defaults.compaction.provider` | string \| null | null |
| `agents.defaults.compaction.qualityGuard` | object \| null | null |
| `agents.defaults.compaction.qualityGuard.enabled` | boolean \| null | null |
| `agents.defaults.compaction.qualityGuard.maxRetries` | integer \| null | null |
| `agents.defaults.compaction.recentTurnsPreserve` | integer \| null | null |
| `agents.defaults.compaction.thinkingLevel` | enum: off \| minimal \| low \| medium \| high \| xhigh \| adaptive \| max \| ultra \| enum: inherit \| null | null |
| `agents.defaults.compaction.timeoutSeconds` | integer \| null | null |
| `agents.defaults.contextInjection` | enum: always \| enum: continuation-skip \| enum: never \| null | null |
| `agents.defaults.contextLimits` | object \| null | null |
| `agents.defaults.contextLimits.memoryGetMaxChars` | integer \| null | null |
| `agents.defaults.contextLimits.postCompactionMaxChars` | integer \| null | null |
| `agents.defaults.contextPruning` | object \| null | null |
| `agents.defaults.contextPruning.hardClear` | object \| null | null |
| `agents.defaults.contextPruning.hardClear.enabled` | boolean \| null | null |
| `agents.defaults.contextPruning.hardClear.placeholder` | string \| null | null |
| `agents.defaults.contextPruning.mode` | enum: off \| enum: cache-ttl \| null | null |
| `agents.defaults.contextPruning.tools` | object \| null | null |
| `agents.defaults.contextPruning.tools.allow` | list of string \| null | null |
| `agents.defaults.contextPruning.tools.deny` | list of string \| null | null |
| `agents.defaults.contextPruning.ttl` | string \| null | null |
| `agents.defaults.cwd` | string \| null | null |
| `agents.defaults.decisionModel` | string \| null | null |
| `agents.defaults.elevatedDefault` | enum: off \| enum: on \| enum: ask \| enum: full \| null | null |
| `agents.defaults.embeddedAgent` | object \| null | null |
| `agents.defaults.embeddedAgent.cyberFailover` | object \| null | null |
| `agents.defaults.embeddedAgent.cyberFailover.cooloffMs` | integer \| null | null |
| `agents.defaults.embeddedAgent.cyberFailover.mode` | enum: auto \| enum: off \| null | null |
| `agents.defaults.embeddedAgent.executionContract` | enum: default \| enum: strict-agentic \| null | null |
| `agents.defaults.embeddedAgent.projectSettingsPolicy` | enum: trusted \| enum: sanitize \| enum: ignore \| null | null |
| `agents.defaults.experimental` | object \| null | null |
| `agents.defaults.experimental.decisionAssistance` | boolean \| null | null |
| `agents.defaults.experimental.localModelLean` | boolean \| null | null |
| `agents.defaults.experimental.usageRankedToolIndex` | boolean \| null | null |
| `agents.defaults.fastModeDefault` | boolean \| enum: auto \| enum: ultrafast \| null | null |
| `agents.defaults.humanDelay` | object \| null | null |
| `agents.defaults.humanDelay.maxMs` | integer \| null | null |
| `agents.defaults.humanDelay.minMs` | integer \| null | null |
| `agents.defaults.humanDelay.mode` | enum: off \| enum: natural \| enum: custom \| null | null |
| `agents.defaults.imageMaxDimensionPx` | integer \| null | null |
| `agents.defaults.imageModel` | string \| object \| null (dynamic keys) | null |
| `agents.defaults.imageModel.*.fallbacks` | list of string \| null | null |
| `agents.defaults.imageModel.*.primary` | string \| null | null |
| `agents.defaults.imageModel.*.timeoutMs` | integer \| null | null |
| `agents.defaults.imageQuality` | enum: auto \| efficient \| balanced \| high \| null | null |
| `agents.defaults.maxConcurrent` | integer \| null | null |
| `agents.defaults.mediaMaxMb` | number \| null | null |
| `agents.defaults.mediaModels` | object \| null | null |
| `agents.defaults.mediaModels.image` | string \| object \| null (dynamic keys) | null |
| `agents.defaults.mediaModels.image.*.fallbacks` | list of string \| null | null |
| `agents.defaults.mediaModels.image.*.primary` | string \| null | null |
| `agents.defaults.mediaModels.image.*.timeoutMs` | integer \| null | null |
| `agents.defaults.mediaModels.music` | string \| object \| null (dynamic keys) | null |
| `agents.defaults.mediaModels.music.*.fallbacks` | list of string \| null | null |
| `agents.defaults.mediaModels.music.*.primary` | string \| null | null |
| `agents.defaults.mediaModels.music.*.timeoutMs` | integer \| null | null |
| `agents.defaults.mediaModels.video` | string \| object \| null (dynamic keys) | null |
| `agents.defaults.mediaModels.video.*.fallbacks` | list of string \| null | null |
| `agents.defaults.mediaModels.video.*.primary` | string \| null | null |
| `agents.defaults.mediaModels.video.*.timeoutMs` | integer \| null | null |
| `agents.defaults.model` | string \| object \| null (dynamic keys) | null |
| `agents.defaults.model.*.fallbacks` | list of string \| null | null |
| `agents.defaults.model.*.primary` | string \| null | null |
| `agents.defaults.modelPolicy` | object \| null | null |
| `agents.defaults.modelPolicy.allow` | list of string \| null | null |
| `agents.defaults.modelSelectionScope` | enum: session \| agent \| global \| null | null |
| `agents.defaults.models` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `agents.defaults.models.*.agentRuntime` | object \| null | null |
| `agents.defaults.models.*.agentRuntime.id` | string \| null | null |
| `agents.defaults.models.*.alias` | string \| null | null |
| `agents.defaults.models.*.codeMode` | boolean \| null | null |
| `agents.defaults.models.*.params` | map of anything \| null | null |
| `agents.defaults.models.*.pickerRuntimes` | list of string \| null | null |
| `agents.defaults.models.*.streaming` | boolean \| null | null |
| `agents.defaults.params` | map of anything \| null | null |
| `agents.defaults.pdfMaxMb` | number \| null | null |
| `agents.defaults.pdfMaxPages` | integer \| null | null |
| `agents.defaults.pdfModel` | string \| object \| null (dynamic keys) | null |
| `agents.defaults.pdfModel.*.fallbacks` | list of string \| null | null |
| `agents.defaults.pdfModel.*.primary` | string \| null | null |
| `agents.defaults.pdfModel.*.timeoutMs` | integer \| null | null |
| `agents.defaults.promptCacheKeepWarm` | boolean \| null | null |
| `agents.defaults.reasoningDefault` | enum: off \| enum: on \| enum: stream \| null | null |
| `agents.defaults.repoRoot` | string \| null | null |
| `agents.defaults.sandbox` | object \| null | null |
| `agents.defaults.sandbox.backend` | string \| null | null |
| `agents.defaults.sandbox.browser` | object \| null | null |
| `agents.defaults.sandbox.browser.allowHostControl` | boolean \| null | null |
| `agents.defaults.sandbox.browser.autoStart` | boolean \| null | null |
| `agents.defaults.sandbox.browser.autoStartTimeoutMs` | integer \| null | null |
| `agents.defaults.sandbox.browser.binds` | list of string \| null | null |
| `agents.defaults.sandbox.browser.cdpPort` | integer \| null | null |
| `agents.defaults.sandbox.browser.cdpSourceRange` | string \| null | null |
| `agents.defaults.sandbox.browser.containerPrefix` | string \| null | null |
| `agents.defaults.sandbox.browser.enabled` | boolean \| null | null |
| `agents.defaults.sandbox.browser.headless` | boolean \| null | null |
| `agents.defaults.sandbox.browser.image` | string \| null | null |
| `agents.defaults.sandbox.browser.network` | string \| null | null |
| `agents.defaults.sandbox.browser.noVncEnabled` | boolean \| null | null |
| `agents.defaults.sandbox.browser.noVncPort` | integer \| null | null |
| `agents.defaults.sandbox.browser.vncPort` | integer \| null | null |
| `agents.defaults.sandbox.docker` | object \| null | null |
| `agents.defaults.sandbox.docker.apparmorProfile` | string \| null | null |
| `agents.defaults.sandbox.docker.binds` | list of string \| null | null |
| `agents.defaults.sandbox.docker.capDrop` | list of string \| null | null |
| `agents.defaults.sandbox.docker.containerPrefix` | string \| null | null |
| `agents.defaults.sandbox.docker.cpus` | number \| null | null |
| `agents.defaults.sandbox.docker.dangerouslyAllowContainerNamespaceJoin` | boolean \| null | null |
| `agents.defaults.sandbox.docker.dangerouslyAllowExternalBindSources` | boolean \| null | null |
| `agents.defaults.sandbox.docker.dangerouslyAllowReservedContainerTargets` | boolean \| null | null |
| `agents.defaults.sandbox.docker.dns` | list of string \| null | null |
| `agents.defaults.sandbox.docker.env` | map of string \| null | null |
| `agents.defaults.sandbox.docker.extraHosts` | list of string \| null | null |
| `agents.defaults.sandbox.docker.gpus` | string \| null | null |
| `agents.defaults.sandbox.docker.image` | string \| null | null |
| `agents.defaults.sandbox.docker.memory` | string \| number \| null | null |
| `agents.defaults.sandbox.docker.memorySwap` | string \| number \| null | null |
| `agents.defaults.sandbox.docker.network` | string \| null | null |
| `agents.defaults.sandbox.docker.pidsLimit` | integer \| null | null |
| `agents.defaults.sandbox.docker.readOnlyRoot` | boolean \| null | null |
| `agents.defaults.sandbox.docker.seccompProfile` | string \| null | null |
| `agents.defaults.sandbox.docker.setupCommand` | string \| null | null |
| `agents.defaults.sandbox.docker.tmpfs` | list of string \| null | null |
| `agents.defaults.sandbox.docker.ulimits` | map of string \| number \| object \| null (dynamic keys) | null |
| `agents.defaults.sandbox.docker.ulimits.*.hard` | integer \| null | null |
| `agents.defaults.sandbox.docker.ulimits.*.soft` | integer \| null | null |
| `agents.defaults.sandbox.docker.user` | string \| null | null |
| `agents.defaults.sandbox.docker.workdir` | string \| null | null |
| `agents.defaults.sandbox.mode` | enum: off \| enum: non-main \| enum: all \| null | null |
| `agents.defaults.sandbox.prune` | object \| null | null |
| `agents.defaults.sandbox.prune.idleHours` | integer \| null | null |
| `agents.defaults.sandbox.prune.maxAgeDays` | integer \| null | null |
| `agents.defaults.sandbox.scope` | enum: session \| enum: agent \| enum: shared \| null | null |
| `agents.defaults.sandbox.sessionToolsVisibility` | enum: spawned \| enum: all \| null | null |
| `agents.defaults.sandbox.ssh` | object \| null | null |
| `agents.defaults.sandbox.ssh.certificateData` | string \| object \| null (dynamic keys) | null |
| `agents.defaults.sandbox.ssh.certificateData.*.source` | enum: env \| file \| exec \| store | null |
| `agents.defaults.sandbox.ssh.certificateData.*.id` | string | null |
| `agents.defaults.sandbox.ssh.certificateData.*.provider` | string | null |
| `agents.defaults.sandbox.ssh.certificateFile` | string \| null | null |
| `agents.defaults.sandbox.ssh.command` | string \| null | null |
| `agents.defaults.sandbox.ssh.identityData` | string \| object \| null (dynamic keys) | null |
| `agents.defaults.sandbox.ssh.identityData.*.source` | enum: env \| file \| exec \| store | null |
| `agents.defaults.sandbox.ssh.identityData.*.id` | string | null |
| `agents.defaults.sandbox.ssh.identityData.*.provider` | string | null |
| `agents.defaults.sandbox.ssh.identityFile` | string \| null | null |
| `agents.defaults.sandbox.ssh.knownHostsData` | string \| object \| null (dynamic keys) | null |
| `agents.defaults.sandbox.ssh.knownHostsData.*.source` | enum: env \| file \| exec \| store | null |
| `agents.defaults.sandbox.ssh.knownHostsData.*.id` | string | null |
| `agents.defaults.sandbox.ssh.knownHostsData.*.provider` | string | null |
| `agents.defaults.sandbox.ssh.knownHostsFile` | string \| null | null |
| `agents.defaults.sandbox.ssh.strictHostKeyChecking` | boolean \| null | null |
| `agents.defaults.sandbox.ssh.target` | string \| null | null |
| `agents.defaults.sandbox.ssh.updateHostKeys` | boolean \| null | null |
| `agents.defaults.sandbox.ssh.workspaceRoot` | string \| null | null |
| `agents.defaults.sandbox.workspaceAccess` | enum: none \| enum: ro \| enum: rw \| null | null |
| `agents.defaults.sandbox.workspaceRoot` | string \| null | null |
| `agents.defaults.sessionStore` | object \| null | null |
| `agents.defaults.sessionStore.agentId` | string \| null | null |
| `agents.defaults.silentReply` | object \| null | null |
| `agents.defaults.silentReply.group` | enum: allow \| enum: disallow \| null | null |
| `agents.defaults.skills` | list of string \| null | null |
| `agents.defaults.skipBootstrap` | boolean \| null | null |
| `agents.defaults.skipOptionalBootstrapFiles` | list of enum: SOUL.md \| USER.md \| HEARTBEAT.md \| IDENTITY.md \| null | null |
| `agents.defaults.startupContext` | object \| null | null |
| `agents.defaults.startupContext.applyOn` | list of enum: new \| enum: reset \| null | null |
| `agents.defaults.startupContext.dailyMemoryDays` | integer \| null | null |
| `agents.defaults.startupContext.enabled` | boolean \| null | null |
| `agents.defaults.startupContext.maxFileBytes` | integer \| null | null |
| `agents.defaults.startupContext.maxFileChars` | integer \| null | null |
| `agents.defaults.startupContext.maxTotalChars` | integer \| null | null |
| `agents.defaults.subagents` | object \| null | null |
| `agents.defaults.subagents.allowAgents` | list of string \| null | null |
| `agents.defaults.subagents.announceTimeoutMs` | integer \| null | null |
| `agents.defaults.subagents.archiveAfterMinutes` | integer \| null | null |
| `agents.defaults.subagents.delegationMode` | enum: suggest \| prefer \| null | null |
| `agents.defaults.subagents.maxChildrenPerAgent` | integer \| null | null |
| `agents.defaults.subagents.maxConcurrent` | integer \| null | null |
| `agents.defaults.subagents.maxSpawnDepth` | integer \| null | null |
| `agents.defaults.subagents.model` | string \| object \| null (dynamic keys) | null |
| `agents.defaults.subagents.model.*.fallbacks` | list of string \| null | null |
| `agents.defaults.subagents.model.*.primary` | string \| null | null |
| `agents.defaults.subagents.requireAgentId` | boolean \| null | null |
| `agents.defaults.subagents.runTimeoutSeconds` | integer \| null | null |
| `agents.defaults.subagents.thinking` | string \| null | null |
| `agents.defaults.systemAgent` | object \| null | null |
| `agents.defaults.systemAgent.agentId` | string \| null | null |
| `agents.defaults.thinkingDefault` | enum: off \| minimal \| low \| medium \| high \| xhigh \| adaptive \| max \| ultra \| null | null |
| `agents.defaults.timeoutSeconds` | integer \| null | null |
| `agents.defaults.toolProgressDetail` | enum: explain \| enum: raw \| null | null |
| `agents.defaults.typingIntervalSeconds` | integer \| null | null |
| `agents.defaults.typingMode` | enum: never \| enum: instant \| enum: thinking \| enum: message \| null | null |
| `agents.defaults.userTimezone` | string \| null | null |
| `agents.defaults.utilityModel` | string \| object \| null (dynamic keys) | null |
| `agents.defaults.utilityModel.*.fallbacks` | list of string \| null | null |
| `agents.defaults.utilityModel.*.primary` | string \| null | null |
| `agents.defaults.verboseDefault` | enum: off \| enum: on \| enum: full \| null | null |
| `agents.defaults.voiceModel` | string \| object \| null (dynamic keys) | null |
| `agents.defaults.voiceModel.*.fallbacks` | list of string \| null | null |
| `agents.defaults.voiceModel.*.primary` | string \| null | null |
| `agents.defaults.voiceModel.*.timeoutMs` | integer \| null | null |
| `agents.defaults.workspace` | string \| null | null |
| `agents.defaults.workspaceFileMode` | enum: 0600 \| 0620 \| 0640 \| 0660 \| null | null |
| `agents.entries` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `agents.entries.*.agentDir` | string \| null | null |
| `agents.entries.*.bootstrapMaxChars` | integer \| null | null |
| `agents.entries.*.bootstrapTotalMaxChars` | integer \| null | null |
| `agents.entries.*.compaction` | object \| null | null |
| `agents.entries.*.compaction.maxSummaryChars` | integer \| null | null |
| `agents.entries.*.contextInjection` | enum: always \| enum: continuation-skip \| enum: never \| null | null |
| `agents.entries.*.contextLimits` | object \| null | null |
| `agents.entries.*.contextLimits.memoryGetMaxChars` | integer \| null | null |
| `agents.entries.*.contextLimits.postCompactionMaxChars` | integer \| null | null |
| `agents.entries.*.cwd` | string \| null | null |
| `agents.entries.*.decisionModel` | string \| null | null |
| `agents.entries.*.default` | boolean \| null | null |
| `agents.entries.*.description` | string \| null | null |
| `agents.entries.*.embeddedAgent` | object \| null | null |
| `agents.entries.*.embeddedAgent.executionContract` | enum: default \| enum: strict-agentic \| null | null |
| `agents.entries.*.experimental` | object \| null | null |
| `agents.entries.*.experimental.localModelLean` | boolean \| null | null |
| `agents.entries.*.fastModeDefault` | boolean \| enum: auto \| enum: ultrafast \| null | null |
| `agents.entries.*.groupChat` | object \| null | null |
| `agents.entries.*.groupChat.historyLimit` | integer \| null | null |
| `agents.entries.*.groupChat.mentionPatterns` | list of string \| null | null |
| `agents.entries.*.groupChat.unmentionedInbound` | enum: user_request \| room_event \| null | null |
| `agents.entries.*.humanDelay` | object \| null | null |
| `agents.entries.*.humanDelay.maxMs` | integer \| null | null |
| `agents.entries.*.humanDelay.minMs` | integer \| null | null |
| `agents.entries.*.humanDelay.mode` | enum: off \| enum: natural \| enum: custom \| null | null |
| `agents.entries.*.identity` | object \| null | null |
| `agents.entries.*.identity.avatar` | string \| null | null |
| `agents.entries.*.identity.emoji` | string \| null | null |
| `agents.entries.*.identity.name` | string \| null | null |
| `agents.entries.*.identity.theme` | string \| null | null |
| `agents.entries.*.memory` | object \| null | null |
| `agents.entries.*.memory.search` | object \| null | null |
| `agents.entries.*.memory.search.cache` | object \| null | null |
| `agents.entries.*.memory.search.cache.enabled` | boolean \| null | null |
| `agents.entries.*.memory.search.documentInputType` | string \| null | null |
| `agents.entries.*.memory.search.enabled` | boolean \| null | null |
| `agents.entries.*.memory.search.experimental` | object \| null | null |
| `agents.entries.*.memory.search.experimental.sessionMemory` | boolean \| null | null |
| `agents.entries.*.memory.search.extraPaths` | list of string \| object \| null (dynamic keys) | null |
| `agents.entries.*.memory.search.extraPaths.*.evergreen` | boolean \| null | null |
| `agents.entries.*.memory.search.extraPaths.*.path` | string | null |
| `agents.entries.*.memory.search.extraPaths.*.pattern` | string \| null | null |
| `agents.entries.*.memory.search.fallback` | string \| null | null |
| `agents.entries.*.memory.search.inputFormat` | object \| null | null |
| `agents.entries.*.memory.search.inputFormat.document` | string | null |
| `agents.entries.*.memory.search.inputFormat.query` | string | null |
| `agents.entries.*.memory.search.inputType` | string \| null | null |
| `agents.entries.*.memory.search.local` | object \| null | null |
| `agents.entries.*.memory.search.local.modelPath` | string \| null | null |
| `agents.entries.*.memory.search.model` | string \| null | null |
| `agents.entries.*.memory.search.multimodal` | object \| null | null |
| `agents.entries.*.memory.search.multimodal.allowPartial` | boolean \| null | null |
| `agents.entries.*.memory.search.multimodal.enabled` | boolean \| null | null |
| `agents.entries.*.memory.search.multimodal.maxFileBytes` | integer \| null | null |
| `agents.entries.*.memory.search.multimodal.modalities` | list of enum: image \| enum: audio \| enum: all \| null | null |
| `agents.entries.*.memory.search.outputDimensionality` | integer \| null | null |
| `agents.entries.*.memory.search.provider` | string \| null | null |
| `agents.entries.*.memory.search.query` | object \| null | null |
| `agents.entries.*.memory.search.query.maxResults` | integer \| null | null |
| `agents.entries.*.memory.search.query.minScore` | number \| null | null |
| `agents.entries.*.memory.search.queryInputType` | string \| null | null |
| `agents.entries.*.memory.search.queryInstruction` | string \| null | null |
| `agents.entries.*.memory.search.rememberAcrossConversations` | boolean \| null | null |
| `agents.entries.*.memory.search.remote` | object \| null | null |
| `agents.entries.*.memory.search.remote.apiKey` | string \| object \| null (dynamic keys) | null |
| `agents.entries.*.memory.search.remote.apiKey.*.source` | enum: env \| file \| exec \| store | null |
| `agents.entries.*.memory.search.remote.apiKey.*.id` | string | null |
| `agents.entries.*.memory.search.remote.apiKey.*.provider` | string | null |
| `agents.entries.*.memory.search.remote.baseUrl` | string \| null | null |
| `agents.entries.*.memory.search.remote.batch` | object \| null | null |
| `agents.entries.*.memory.search.remote.batch.enabled` | boolean \| null | null |
| `agents.entries.*.memory.search.remote.headers` | map of string \| null | null |
| `agents.entries.*.memory.search.sources` | list of enum: memory \| enum: sessions \| null | null |
| `agents.entries.*.memory.search.store` | object \| null | null |
| `agents.entries.*.memory.search.store.fts` | object \| null | null |
| `agents.entries.*.memory.search.store.fts.tokenizer` | enum: unicode61 \| enum: trigram \| null | null |
| `agents.entries.*.memory.search.store.vector` | object \| null | null |
| `agents.entries.*.memory.search.store.vector.enabled` | boolean \| null | null |
| `agents.entries.*.memory.search.store.vector.extensionPath` | string \| null | null |
| `agents.entries.*.model` | string \| object \| null (dynamic keys) | null |
| `agents.entries.*.model.*.fallbacks` | list of string \| null | null |
| `agents.entries.*.model.*.primary` | string \| null | null |
| `agents.entries.*.modelPolicy` | object \| null | null |
| `agents.entries.*.modelPolicy.allow` | list of string \| null | null |
| `agents.entries.*.models` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `agents.entries.*.models.*.agentRuntime` | object \| null | null |
| `agents.entries.*.models.*.agentRuntime.id` | string \| null | null |
| `agents.entries.*.models.*.alias` | string \| null | null |
| `agents.entries.*.models.*.codeMode` | boolean \| null | null |
| `agents.entries.*.models.*.params` | map of anything \| null | null |
| `agents.entries.*.models.*.pickerRuntimes` | list of string \| null | null |
| `agents.entries.*.models.*.streaming` | boolean \| null | null |
| `agents.entries.*.name` | string \| null | null |
| `agents.entries.*.nativeRuntimeConsent` | list of string \| null | null |
| `agents.entries.*.newSessionPermissionMode` | enum: read-only \| guarded \| workspace \| full \| null | null |
| `agents.entries.*.params` | map of anything \| null | null |
| `agents.entries.*.reasoningDefault` | enum: on \| off \| stream \| null | null |
| `agents.entries.*.recommendedPrompts` | anything \| null | null |
| `agents.entries.*.runtime` | object \| null | null |
| `agents.entries.*.runtime.type` | enum: embedded \| acp | null |
| `agents.entries.*.runtime.acp` | object \| null | null |
| `agents.entries.*.runtime.acp.agent` | string \| null | null |
| `agents.entries.*.runtime.acp.backend` | string \| null | null |
| `agents.entries.*.runtime.acp.cwd` | string \| null | null |
| `agents.entries.*.runtime.acp.mode` | enum: persistent \| oneshot \| null | null |
| `agents.entries.*.sandbox` | object \| null | null |
| `agents.entries.*.sandbox.backend` | string \| null | null |
| `agents.entries.*.sandbox.browser` | object \| null | null |
| `agents.entries.*.sandbox.browser.allowHostControl` | boolean \| null | null |
| `agents.entries.*.sandbox.browser.autoStart` | boolean \| null | null |
| `agents.entries.*.sandbox.browser.autoStartTimeoutMs` | integer \| null | null |
| `agents.entries.*.sandbox.browser.binds` | list of string \| null | null |
| `agents.entries.*.sandbox.browser.cdpPort` | integer \| null | null |
| `agents.entries.*.sandbox.browser.cdpSourceRange` | string \| null | null |
| `agents.entries.*.sandbox.browser.containerPrefix` | string \| null | null |
| `agents.entries.*.sandbox.browser.enabled` | boolean \| null | null |
| `agents.entries.*.sandbox.browser.headless` | boolean \| null | null |
| `agents.entries.*.sandbox.browser.image` | string \| null | null |
| `agents.entries.*.sandbox.browser.network` | string \| null | null |
| `agents.entries.*.sandbox.browser.noVncEnabled` | boolean \| null | null |
| `agents.entries.*.sandbox.browser.noVncPort` | integer \| null | null |
| `agents.entries.*.sandbox.browser.vncPort` | integer \| null | null |
| `agents.entries.*.sandbox.docker` | object \| null | null |
| `agents.entries.*.sandbox.docker.apparmorProfile` | string \| null | null |
| `agents.entries.*.sandbox.docker.binds` | list of string \| null | null |
| `agents.entries.*.sandbox.docker.capDrop` | list of string \| null | null |
| `agents.entries.*.sandbox.docker.containerPrefix` | string \| null | null |
| `agents.entries.*.sandbox.docker.cpus` | number \| null | null |
| `agents.entries.*.sandbox.docker.dangerouslyAllowContainerNamespaceJoin` | boolean \| null | null |
| `agents.entries.*.sandbox.docker.dangerouslyAllowExternalBindSources` | boolean \| null | null |
| `agents.entries.*.sandbox.docker.dangerouslyAllowReservedContainerTargets` | boolean \| null | null |
| `agents.entries.*.sandbox.docker.dns` | list of string \| null | null |
| `agents.entries.*.sandbox.docker.env` | map of string \| null | null |
| `agents.entries.*.sandbox.docker.extraHosts` | list of string \| null | null |
| `agents.entries.*.sandbox.docker.gpus` | string \| null | null |
| `agents.entries.*.sandbox.docker.image` | string \| null | null |
| `agents.entries.*.sandbox.docker.memory` | string \| number \| null | null |
| `agents.entries.*.sandbox.docker.memorySwap` | string \| number \| null | null |
| `agents.entries.*.sandbox.docker.network` | string \| null | null |
| `agents.entries.*.sandbox.docker.pidsLimit` | integer \| null | null |
| `agents.entries.*.sandbox.docker.readOnlyRoot` | boolean \| null | null |
| `agents.entries.*.sandbox.docker.seccompProfile` | string \| null | null |
| `agents.entries.*.sandbox.docker.setupCommand` | string \| null | null |
| `agents.entries.*.sandbox.docker.tmpfs` | list of string \| null | null |
| `agents.entries.*.sandbox.docker.ulimits` | map of string \| number \| object \| null (dynamic keys) | null |
| `agents.entries.*.sandbox.docker.ulimits.*.hard` | integer \| null | null |
| `agents.entries.*.sandbox.docker.ulimits.*.soft` | integer \| null | null |
| `agents.entries.*.sandbox.docker.user` | string \| null | null |
| `agents.entries.*.sandbox.docker.workdir` | string \| null | null |
| `agents.entries.*.sandbox.mode` | enum: off \| enum: non-main \| enum: all \| null | null |
| `agents.entries.*.sandbox.prune` | object \| null | null |
| `agents.entries.*.sandbox.prune.idleHours` | integer \| null | null |
| `agents.entries.*.sandbox.prune.maxAgeDays` | integer \| null | null |
| `agents.entries.*.sandbox.scope` | enum: session \| enum: agent \| enum: shared \| null | null |
| `agents.entries.*.sandbox.sessionToolsVisibility` | enum: spawned \| enum: all \| null | null |
| `agents.entries.*.sandbox.ssh` | object \| null | null |
| `agents.entries.*.sandbox.ssh.certificateData` | string \| object \| null (dynamic keys) | null |
| `agents.entries.*.sandbox.ssh.certificateData.*.source` | enum: env \| file \| exec \| store | null |
| `agents.entries.*.sandbox.ssh.certificateData.*.id` | string | null |
| `agents.entries.*.sandbox.ssh.certificateData.*.provider` | string | null |
| `agents.entries.*.sandbox.ssh.certificateFile` | string \| null | null |
| `agents.entries.*.sandbox.ssh.command` | string \| null | null |
| `agents.entries.*.sandbox.ssh.identityData` | string \| object \| null (dynamic keys) | null |
| `agents.entries.*.sandbox.ssh.identityData.*.source` | enum: env \| file \| exec \| store | null |
| `agents.entries.*.sandbox.ssh.identityData.*.id` | string | null |
| `agents.entries.*.sandbox.ssh.identityData.*.provider` | string | null |
| `agents.entries.*.sandbox.ssh.identityFile` | string \| null | null |
| `agents.entries.*.sandbox.ssh.knownHostsData` | string \| object \| null (dynamic keys) | null |
| `agents.entries.*.sandbox.ssh.knownHostsData.*.source` | enum: env \| file \| exec \| store | null |
| `agents.entries.*.sandbox.ssh.knownHostsData.*.id` | string | null |
| `agents.entries.*.sandbox.ssh.knownHostsData.*.provider` | string | null |
| `agents.entries.*.sandbox.ssh.knownHostsFile` | string \| null | null |
| `agents.entries.*.sandbox.ssh.strictHostKeyChecking` | boolean \| null | null |
| `agents.entries.*.sandbox.ssh.target` | string \| null | null |
| `agents.entries.*.sandbox.ssh.updateHostKeys` | boolean \| null | null |
| `agents.entries.*.sandbox.ssh.workspaceRoot` | string \| null | null |
| `agents.entries.*.sandbox.workspaceAccess` | enum: none \| enum: ro \| enum: rw \| null | null |
| `agents.entries.*.sandbox.workspaceRoot` | string \| null | null |
| `agents.entries.*.sharedUserDir` | string \| null | null |
| `agents.entries.*.skills` | list of string \| null | null |
| `agents.entries.*.skillsLimits` | object \| null | null |
| `agents.entries.*.skillsLimits.maxSkillsPromptChars` | integer \| null | null |
| `agents.entries.*.subagents` | object \| null | null |
| `agents.entries.*.subagents.allowAgents` | list of string \| null | null |
| `agents.entries.*.subagents.delegateToolsTo` | list of string \| null | null |
| `agents.entries.*.subagents.delegationMode` | enum: suggest \| prefer \| null | null |
| `agents.entries.*.subagents.model` | string \| object \| null (dynamic keys) | null |
| `agents.entries.*.subagents.model.*.fallbacks` | list of string \| null | null |
| `agents.entries.*.subagents.model.*.primary` | string \| null | null |
| `agents.entries.*.subagents.requireAgentId` | boolean \| null | null |
| `agents.entries.*.subagents.thinking` | string \| null | null |
| `agents.entries.*.thinkingDefault` | enum: off \| minimal \| low \| medium \| high \| xhigh \| adaptive \| max \| ultra \| null | null |
| `agents.entries.*.toolProgressDetail` | enum: explain \| raw \| null | null |
| `agents.entries.*.tools` | object \| null | null |
| `agents.entries.*.tools.agentToAgent` | object \| null | null |
| `agents.entries.*.tools.agentToAgent.send` | list of string \| null | null |
| `agents.entries.*.tools.allow` | list of string \| null | null |
| `agents.entries.*.tools.alsoAllow` | list of string \| null | null |
| `agents.entries.*.tools.byProvider` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `agents.entries.*.tools.byProvider.*.allow` | list of string \| null | null |
| `agents.entries.*.tools.byProvider.*.alsoAllow` | list of string \| null | null |
| `agents.entries.*.tools.byProvider.*.deny` | list of string \| null | null |
| `agents.entries.*.tools.byProvider.*.exec` | object \| null | null |
| `agents.entries.*.tools.byProvider.*.exec.mode` | enum: deny \| allowlist \| ask \| auto \| full \| null | null |
| `agents.entries.*.tools.byProvider.*.profile` | enum: minimal \| enum: coding \| enum: messaging \| enum: full \| null | null |
| `agents.entries.*.tools.codeMode` | boolean \| enum: auto \| object \| null (dynamic keys) | null |
| `agents.entries.*.tools.codeMode.*.enabled` | boolean \| enum: auto \| null | null |
| `agents.entries.*.tools.codeMode.*.executor` | enum: node \| quickjs \| null | null |
| `agents.entries.*.tools.codeMode.*.maxOutputBytes` | integer \| null | null |
| `agents.entries.*.tools.codeMode.*.maxPendingToolCalls` | integer \| null | null |
| `agents.entries.*.tools.codeMode.*.maxSearchLimit` | integer \| null | null |
| `agents.entries.*.tools.codeMode.*.maxSnapshotBytes` | integer \| null | null |
| `agents.entries.*.tools.codeMode.*.memoryLimitBytes` | integer \| null | null |
| `agents.entries.*.tools.codeMode.*.mode` | enum: only \| null | null |
| `agents.entries.*.tools.codeMode.*.searchDefaultLimit` | integer \| null | null |
| `agents.entries.*.tools.codeMode.*.snapshotTtlSeconds` | integer \| null | null |
| `agents.entries.*.tools.codeMode.*.timeoutMs` | integer \| null | null |
| `agents.entries.*.tools.deny` | list of string \| null | null |
| `agents.entries.*.tools.elevated` | object \| null | null |
| `agents.entries.*.tools.elevated.allowFrom` | map of list of string \| number \| null | null |
| `agents.entries.*.tools.elevated.enabled` | boolean \| null | null |
| `agents.entries.*.tools.exec` | object \| null | null |
| `agents.entries.*.tools.exec.applyPatch` | object \| null | null |
| `agents.entries.*.tools.exec.applyPatch.allowModels` | list of string \| null | null |
| `agents.entries.*.tools.exec.applyPatch.enabled` | boolean \| null | null |
| `agents.entries.*.tools.exec.applyPatch.workspaceOnly` | boolean \| null | null |
| `agents.entries.*.tools.exec.approvalRunningNoticeMs` | integer \| null | null |
| `agents.entries.*.tools.exec.ask` | enum: off \| on-miss \| always \| null | null |
| `agents.entries.*.tools.exec.backgroundMs` | integer \| null | null |
| `agents.entries.*.tools.exec.cleanupMs` | integer \| null | null |
| `agents.entries.*.tools.exec.commandHighlighting` | boolean \| null | null |
| `agents.entries.*.tools.exec.grantExpiryDays` | integer \| null | null |
| `agents.entries.*.tools.exec.host` | enum: auto \| sandbox \| gateway \| node \| null | null |
| `agents.entries.*.tools.exec.mode` | enum: deny \| allowlist \| ask \| auto \| full \| null | null |
| `agents.entries.*.tools.exec.node` | string \| null | null |
| `agents.entries.*.tools.exec.notifyOnExit` | boolean \| null | null |
| `agents.entries.*.tools.exec.notifyOnExitEmptySuccess` | boolean \| null | null |
| `agents.entries.*.tools.exec.pathPrepend` | list of string \| null | null |
| `agents.entries.*.tools.exec.reviewer` | object \| null | null |
| `agents.entries.*.tools.exec.reviewer.fastMode` | boolean \| null | null |
| `agents.entries.*.tools.exec.reviewer.model` | string \| object \| null (dynamic keys) | null |
| `agents.entries.*.tools.exec.reviewer.model.*.fallbacks` | list of string \| null | null |
| `agents.entries.*.tools.exec.reviewer.model.*.primary` | string \| null | null |
| `agents.entries.*.tools.exec.reviewer.thinking` | enum: minimal \| low \| medium \| high \| xhigh \| max \| null | null |
| `agents.entries.*.tools.exec.reviewer.timeoutMs` | integer \| null | null |
| `agents.entries.*.tools.exec.safeBinProfiles` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `agents.entries.*.tools.exec.safeBinProfiles.*.allowedValueFlags` | list of string \| null | null |
| `agents.entries.*.tools.exec.safeBinProfiles.*.deniedFlags` | list of string \| null | null |
| `agents.entries.*.tools.exec.safeBinProfiles.*.maxPositional` | integer \| null | null |
| `agents.entries.*.tools.exec.safeBinProfiles.*.minPositional` | integer \| null | null |
| `agents.entries.*.tools.exec.safeBinTrustedDirs` | list of string \| null | null |
| `agents.entries.*.tools.exec.safeBins` | list of string \| null | null |
| `agents.entries.*.tools.exec.security` | enum: deny \| allowlist \| full \| null | null |
| `agents.entries.*.tools.exec.strictInlineEval` | boolean \| null | null |
| `agents.entries.*.tools.exec.timeoutSeconds` | integer \| null | null |
| `agents.entries.*.tools.fs` | object \| null | null |
| `agents.entries.*.tools.fs.workspaceOnly` | boolean \| null | null |
| `agents.entries.*.tools.github` | object \| object \| null (dynamic keys) | null |
| `agents.entries.*.tools.github.*.allowInSandbox` | boolean \| null | null |
| `agents.entries.*.tools.github.*.gitAuthor` | object \| null | null |
| `agents.entries.*.tools.github.*.gitAuthor.email` | string \| null | null |
| `agents.entries.*.tools.github.*.gitAuthor.name` | string \| null | null |
| `agents.entries.*.tools.github.*.kind` | enum: oauth \| null | null |
| `agents.entries.*.tools.github.*.profileId` | string | null |
| `agents.entries.*.tools.loopDetection` | object \| null | null |
| `agents.entries.*.tools.loopDetection.enabled` | boolean \| null | null |
| `agents.entries.*.tools.message` | object \| null | null |
| `agents.entries.*.tools.message.actions` | object \| null | null |
| `agents.entries.*.tools.message.actions.allow` | list of string \| null | null |
| `agents.entries.*.tools.message.broadcast` | object \| null | null |
| `agents.entries.*.tools.message.broadcast.enabled` | boolean \| null | null |
| `agents.entries.*.tools.message.crossContext` | object \| null | null |
| `agents.entries.*.tools.message.crossContext.allowAcrossProviders` | boolean \| null | null |
| `agents.entries.*.tools.message.crossContext.allowWithinProvider` | boolean \| null | null |
| `agents.entries.*.tools.message.crossContext.marker` | object \| null | null |
| `agents.entries.*.tools.message.crossContext.marker.enabled` | boolean \| null | null |
| `agents.entries.*.tools.message.crossContext.marker.prefix` | string \| null | null |
| `agents.entries.*.tools.message.crossContext.marker.suffix` | string \| null | null |
| `agents.entries.*.tools.openclaw` | object \| null | null |
| `agents.entries.*.tools.openclaw.autoApproveChanges` | boolean \| null | null |
| `agents.entries.*.tools.profile` | enum: minimal \| enum: coding \| enum: messaging \| enum: full \| null | null |
| `agents.entries.*.tools.sandbox` | object \| null | null |
| `agents.entries.*.tools.sandbox.tools` | object \| null | null |
| `agents.entries.*.tools.sandbox.tools.allow` | list of string \| null | null |
| `agents.entries.*.tools.sandbox.tools.alsoAllow` | list of string \| null | null |
| `agents.entries.*.tools.sandbox.tools.deny` | list of string \| null | null |
| `agents.entries.*.tools.swarm` | boolean \| object \| null (dynamic keys) | null |
| `agents.entries.*.tools.swarm.*.defaultAgentId` | string \| null | null |
| `agents.entries.*.tools.swarm.*.enabled` | boolean \| null | null |
| `agents.entries.*.tools.swarm.*.maxChildrenPerGroup` | integer \| null | null |
| `agents.entries.*.tools.swarm.*.maxConcurrent` | integer \| null | null |
| `agents.entries.*.tools.swarm.*.maxTotalPerGroup` | integer \| null | null |
| `agents.entries.*.tools.swarm.*.waitTimeoutSecondsMax` | integer \| null | null |
| `agents.entries.*.tools.toolsBySender` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `agents.entries.*.tools.toolsBySender.*.allow` | list of string \| null | null |
| `agents.entries.*.tools.toolsBySender.*.alsoAllow` | list of string \| null | null |
| `agents.entries.*.tools.toolsBySender.*.deny` | list of string \| null | null |
| `agents.entries.*.tts` | object \| null | null |
| `agents.entries.*.tts.auto` | enum: off \| always \| inbound \| tagged \| null | null |
| `agents.entries.*.tts.enabled` | boolean \| null | null |
| `agents.entries.*.tts.maxTextLength` | integer \| null | null |
| `agents.entries.*.tts.mode` | enum: final \| all \| null | null |
| `agents.entries.*.tts.modelOverrides` | object \| null | null |
| `agents.entries.*.tts.modelOverrides.allowModelId` | boolean \| null | null |
| `agents.entries.*.tts.modelOverrides.allowNormalization` | boolean \| null | null |
| `agents.entries.*.tts.modelOverrides.allowProvider` | boolean \| null | null |
| `agents.entries.*.tts.modelOverrides.allowSeed` | boolean \| null | null |
| `agents.entries.*.tts.modelOverrides.allowText` | boolean \| null | null |
| `agents.entries.*.tts.modelOverrides.allowVoice` | boolean \| null | null |
| `agents.entries.*.tts.modelOverrides.allowVoiceSettings` | boolean \| null | null |
| `agents.entries.*.tts.modelOverrides.enabled` | boolean \| null | null |
| `agents.entries.*.tts.persona` | string \| null | null |
| `agents.entries.*.tts.personas` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `agents.entries.*.tts.personas.*.description` | string \| null | null |
| `agents.entries.*.tts.personas.*.fallbackPolicy` | enum: preserve-persona \| enum: provider-defaults \| enum: fail \| null | null |
| `agents.entries.*.tts.personas.*.label` | string \| null | null |
| `agents.entries.*.tts.personas.*.provider` | string \| null | null |
| `agents.entries.*.tts.personas.*.providers` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `agents.entries.*.tts.personas.*.providers.*.apiKey` | string \| object \| null (dynamic keys) | null |
| `agents.entries.*.tts.personas.*.providers.*.apiKey.*.source` | enum: env \| file \| exec \| store | null |
| `agents.entries.*.tts.personas.*.providers.*.apiKey.*.id` | string | null |
| `agents.entries.*.tts.personas.*.providers.*.apiKey.*.provider` | string | null |
| `agents.entries.*.tts.prefsPath` | string \| null | null |
| `agents.entries.*.tts.provider` | string \| null | null |
| `agents.entries.*.tts.providers` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `agents.entries.*.tts.providers.*.apiKey` | string \| object \| null (dynamic keys) | null |
| `agents.entries.*.tts.providers.*.apiKey.*.source` | enum: env \| file \| exec \| store | null |
| `agents.entries.*.tts.providers.*.apiKey.*.id` | string | null |
| `agents.entries.*.tts.providers.*.apiKey.*.provider` | string | null |
| `agents.entries.*.tts.summaryModel` | string \| null | null |
| `agents.entries.*.tts.timeoutMs` | integer \| null | null |
| `agents.entries.*.typingMode` | enum: never \| enum: instant \| enum: thinking \| enum: message \| null | null |
| `agents.entries.*.utilityModel` | string \| object \| null (dynamic keys) | null |
| `agents.entries.*.utilityModel.*.fallbacks` | list of string \| null | null |
| `agents.entries.*.utilityModel.*.primary` | string \| null | null |
| `agents.entries.*.verboseDefault` | enum: off \| on \| full \| null | null |
| `agents.entries.*.workspace` | string \| null | null |
| `agents.entries.*.workspaceFileMode` | enum: 0600 \| 0620 \| 0640 \| 0660 \| null | null |
| `agents.ownership` | enum: explicit \| null | null |

## approvals

| Option | Type | Default |
| --- | --- | --- |
| `approvals` | object \| null | null |
| `approvals.exec` | object \| null | null |
| `approvals.exec.agentFilter` | list of string \| null | null |
| `approvals.exec.enabled` | boolean \| null | null |
| `approvals.exec.mode` | enum: session \| enum: targets \| enum: both \| null | null |
| `approvals.exec.sessionFilter` | list of string \| null | null |
| `approvals.exec.targets` | list of object \| null (dynamic keys) | null |
| `approvals.exec.targets.*.accountId` | string \| null | null |
| `approvals.exec.targets.*.channel` | string | null |
| `approvals.exec.targets.*.threadId` | string \| number \| null | null |
| `approvals.exec.targets.*.to` | string | null |
| `approvals.plugin` | object \| null | null |
| `approvals.plugin.agentFilter` | list of string \| null | null |
| `approvals.plugin.enabled` | boolean \| null | null |
| `approvals.plugin.mode` | enum: session \| enum: targets \| enum: both \| null | null |
| `approvals.plugin.sessionFilter` | list of string \| null | null |
| `approvals.plugin.slack` | object \| null | null |
| `approvals.plugin.slack.approvers` | list of string \| null | null |
| `approvals.plugin.slack.plugins` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `approvals.plugin.slack.plugins.*.approvers` | list of string \| null | null |
| `approvals.plugin.slack.plugins.*.tools` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `approvals.plugin.slack.plugins.*.tools.*.approvers` | list of string | null |
| `approvals.plugin.targets` | list of object \| null (dynamic keys) | null |
| `approvals.plugin.targets.*.accountId` | string \| null | null |
| `approvals.plugin.targets.*.channel` | string | null |
| `approvals.plugin.targets.*.threadId` | string \| number \| null | null |
| `approvals.plugin.targets.*.to` | string | null |

## attachments

| Option | Type | Default |
| --- | --- | --- |
| `attachments` | object \| null | null |
| `attachments.ttlHours` | integer \| null | null |

## auth

| Option | Type | Default |
| --- | --- | --- |
| `auth` | object \| null | null |
| `auth.order` | map of list of string \| null | null |
| `auth.profiles` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `auth.profiles.*.displayName` | string \| null | null |
| `auth.profiles.*.email` | string \| null | null |
| `auth.profiles.*.mode` | enum: api_key \| enum: aws-sdk \| enum: oauth \| enum: token | null |
| `auth.profiles.*.provider` | string | null |

## bindings

| Option | Type | Default |
| --- | --- | --- |
| `bindings` | list of object \| object \| null (dynamic keys) | null |
| `bindings.*.agentId` | string | null |
| `bindings.*.comment` | string \| null | null |
| `bindings.*.match` | object | null |
| `bindings.*.match.accountId` | string \| null | null |
| `bindings.*.match.channel` | string | null |
| `bindings.*.match.guildId` | string \| null | null |
| `bindings.*.match.peer` | object \| null | null |
| `bindings.*.match.peer.id` | string | null |
| `bindings.*.match.peer.kind` | enum: direct \| enum: group \| enum: channel | null |
| `bindings.*.match.roles` | list of string \| null | null |
| `bindings.*.match.teamId` | string \| null | null |
| `bindings.*.session` | object \| null | null |
| `bindings.*.session.dmScope` | enum: main \| per-peer \| per-channel-peer \| per-account-channel-peer \| null | null |
| `bindings.*.session.groupScope` | enum: main \| per-group \| null | null |
| `bindings.*.type` | enum: route \| null | null |

## broadcast

| Option | Type | Default |
| --- | --- | --- |
| `broadcast` | object \| null | null |
| `broadcast.strategy` | enum: parallel \| sequential \| null | null |

## browser

| Option | Type | Default |
| --- | --- | --- |
| `browser` | object \| null | null |
| `browser.allowSystemProfileImport` | boolean \| null | null |
| `browser.attachOnly` | boolean \| null | null |
| `browser.cdpUrl` | string \| null | null |
| `browser.defaultProfile` | string \| null | null |
| `browser.enabled` | boolean \| null | null |
| `browser.evaluateEnabled` | boolean \| null | null |
| `browser.executablePath` | string \| null | null |
| `browser.extensionRelay` | object \| null | null |
| `browser.extensionRelay.allowLegacyAuth` | boolean \| null | null |
| `browser.extraArgs` | list of string \| null | null |
| `browser.headless` | boolean \| null | null |
| `browser.noSandbox` | boolean \| null | null |
| `browser.profiles` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `browser.profiles.*.attachOnly` | boolean \| null | null |
| `browser.profiles.*.cdpPort` | integer \| null | null |
| `browser.profiles.*.cdpUrl` | string \| null | null |
| `browser.profiles.*.driver` | enum: openclaw \| enum: clawd \| enum: existing-session \| enum: extension \| null | null |
| `browser.profiles.*.engine` | enum: chromium \| lightpanda \| kitesurf \| null | null |
| `browser.profiles.*.executablePath` | string \| null | null |
| `browser.profiles.*.headless` | boolean \| null | null |
| `browser.profiles.*.mcpArgs` | list of string \| null | null |
| `browser.profiles.*.mcpCommand` | string \| null | null |
| `browser.profiles.*.userDataDir` | string \| null | null |
| `browser.snapshotDefaults` | object \| null | null |
| `browser.snapshotDefaults.mode` | enum: efficient \| null | null |
| `browser.ssrfPolicy` | object \| null | null |
| `browser.ssrfPolicy.allowIpv6UniqueLocalRange` | boolean \| null | null |
| `browser.ssrfPolicy.allowRfc2544BenchmarkRange` | boolean \| null | null |
| `browser.ssrfPolicy.allowedHostnames` | list of string \| null | null |
| `browser.ssrfPolicy.blockedHostnames` | list of string \| null | null |
| `browser.ssrfPolicy.dangerouslyAllowPrivateNetwork` | boolean \| null | null |
| `browser.tabCleanup` | object \| null | null |
| `browser.tabCleanup.enabled` | boolean \| null | null |

## channels

| Option | Type | Default |
| --- | --- | --- |
| `channels` | object (open: freeform per-key config) \| null | null |
| `channels.defaults` | object \| null | null |
| `channels.defaults.botLoopProtection` | object \| null | null |
| `channels.defaults.botLoopProtection.cooldownSeconds` | integer \| null | null |
| `channels.defaults.botLoopProtection.enabled` | boolean \| null | null |
| `channels.defaults.botLoopProtection.maxEventsPerWindow` | integer \| null | null |
| `channels.defaults.botLoopProtection.windowSeconds` | integer \| null | null |
| `channels.defaults.contextVisibility` | enum: all \| allowlist \| allowlist_quote \| null | null |
| `channels.defaults.groupPolicy` | enum: open \| disabled \| allowlist \| null | null |
| `channels.defaults.implicitMentions` | object \| null | null |
| `channels.defaults.implicitMentions.quotedBot` | boolean \| null | null |
| `channels.defaults.implicitMentions.replyToBot` | boolean \| null | null |
| `channels.defaults.implicitMentions.threadParticipation` | boolean \| null | null |
| `channels.modelByChannel` | map of map of string \| null | null |

## cloudWorkers

| Option | Type | Default |
| --- | --- | --- |
| `cloudWorkers` | object \| null | null |
| `cloudWorkers.desktop` | boolean \| null | null |
| `cloudWorkers.preparedPool` | object \| null | null |
| `cloudWorkers.preparedPool.maxTotal` | integer \| null | null |
| `cloudWorkers.profiles` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `cloudWorkers.profiles.*.install` | enum: bundle \| npm \| null | null |
| `cloudWorkers.profiles.*.provider` | string | null |
| `cloudWorkers.profiles.*.readyWorkers` | integer \| null | null |
| `cloudWorkers.profiles.*.settings` | map of anything \| null | null |
| `cloudWorkers.profiles.*.suspendAfter` | string \| null | null |
| `cloudWorkers.profiles.*.workspaceDurability` | object \| object \| null (dynamic keys) | null |
| `cloudWorkers.profiles.*.workspaceDurability.*.mode` | enum: mirrored | null |
| `cloudWorkers.projectProfiles` | map of string \| null | null |
| `cloudWorkers.requiredProfile` | string \| null | null |

## commands

| Option | Type | Default |
| --- | --- | --- |
| `commands` | object \| null | null |
| `commands.allowFrom` | map of list of string \| number \| null | null |
| `commands.bash` | boolean \| null | null |
| `commands.bashForegroundMs` | integer \| null | null |
| `commands.config` | boolean \| null | null |
| `commands.debug` | boolean \| null | null |
| `commands.mcp` | boolean \| null | null |
| `commands.native` | boolean \| enum: auto \| null | null |
| `commands.nativeSkills` | boolean \| enum: auto \| null | null |
| `commands.ownerAllowFrom` | list of string \| number \| null | null |
| `commands.plugins` | boolean \| null | null |
| `commands.restart` | boolean \| null | null |
| `commands.text` | boolean \| null | null |

## cron

| Option | Type | Default |
| --- | --- | --- |
| `cron` | object \| null | null |
| `cron.agents` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `cron.agents.*.delivery` | object \| null | null |
| `cron.agents.*.delivery.accountId` | string \| null | null |
| `cron.agents.*.delivery.channel` | string \| null | null |
| `cron.agents.*.delivery.threadId` | string \| integer \| null | null |
| `cron.agents.*.delivery.to` | string | null |
| `cron.agents.*.failureAlert` | object \| null | null |
| `cron.agents.*.failureAlert.accountId` | string \| null | null |
| `cron.agents.*.failureAlert.channel` | string \| null | null |
| `cron.agents.*.failureAlert.mode` | enum: announce \| webhook \| null | null |
| `cron.agents.*.failureAlert.threadId` | string \| integer \| null | null |
| `cron.agents.*.failureAlert.to` | string \| null | null |
| `cron.creators` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `cron.creators.*.delivery` | object \| null | null |
| `cron.creators.*.delivery.accountId` | string \| null | null |
| `cron.creators.*.delivery.channel` | string \| null | null |
| `cron.creators.*.delivery.threadId` | string \| integer \| null | null |
| `cron.creators.*.delivery.to` | string | null |
| `cron.creators.*.failureAlert` | object \| null | null |
| `cron.creators.*.failureAlert.accountId` | string \| null | null |
| `cron.creators.*.failureAlert.channel` | string \| null | null |
| `cron.creators.*.failureAlert.mode` | enum: announce \| webhook \| null | null |
| `cron.creators.*.failureAlert.threadId` | string \| integer \| null | null |
| `cron.creators.*.failureAlert.to` | string \| null | null |
| `cron.defaultTools` | list of string \| null | null |
| `cron.delivery` | object \| null | null |
| `cron.delivery.accountId` | string \| null | null |
| `cron.delivery.channel` | string \| null | null |
| `cron.delivery.threadId` | string \| integer \| null | null |
| `cron.delivery.to` | string | null |
| `cron.enabled` | boolean \| null | null |
| `cron.failureAlert` | object \| null | null |
| `cron.failureAlert.accountId` | string \| null | null |
| `cron.failureAlert.after` | integer \| null | null |
| `cron.failureAlert.channel` | string \| null | null |
| `cron.failureAlert.cooldownMs` | integer \| null | null |
| `cron.failureAlert.enabled` | boolean \| null | null |
| `cron.failureAlert.includeSkipped` | boolean \| null | null |
| `cron.failureAlert.mode` | enum: announce \| webhook \| null | null |
| `cron.failureAlert.threadId` | string \| integer \| null | null |
| `cron.failureAlert.to` | string \| null | null |
| `cron.sessionRetention` | string \| t.enum [ false ] \| null | null |
| `cron.skipMissedJobs` | boolean \| null | null |
| `cron.triggers` | object \| null | null |
| `cron.triggers.enabled` | boolean \| null | null |
| `cron.webhookSsrfPolicy` | object \| null | null |
| `cron.webhookSsrfPolicy.allowIpv6UniqueLocalRange` | boolean \| null | null |
| `cron.webhookSsrfPolicy.allowRfc2544BenchmarkRange` | boolean \| null | null |
| `cron.webhookSsrfPolicy.allowedHostnames` | list of string \| null | null |
| `cron.webhookSsrfPolicy.blockedHostnames` | list of string \| null | null |
| `cron.webhookSsrfPolicy.dangerouslyAllowPrivateNetwork` | boolean \| null | null |
| `cron.webhookToken` | string \| object \| null (dynamic keys) | null |
| `cron.webhookToken.*.source` | enum: env \| file \| exec \| store | null |
| `cron.webhookToken.*.id` | string | null |
| `cron.webhookToken.*.provider` | string | null |

## database

| Option | Type | Default |
| --- | --- | --- |
| `database` | object \| null | null |
| `database.engine` | enum: sqlite \| postgres \| null | null |
| `database.families` | object \| null | null |
| `database.families.agent` | object \| null | null |
| `database.families.agent.engine` | enum: sqlite \| postgres | null |
| `database.families.logbook` | object \| null | null |
| `database.families.logbook.engine` | enum: sqlite \| postgres | null |
| `database.families.state` | object \| null | null |
| `database.families.state.engine` | enum: sqlite \| postgres | null |
| `database.families.team-reports` | object \| null | null |
| `database.families.team-reports.engine` | enum: sqlite \| postgres | null |
| `database.families.workboard` | object \| null | null |
| `database.families.workboard.engine` | enum: sqlite \| postgres | null |
| `database.postgres` | object \| null | null |
| `database.postgres.connection` | string \| object \| null (dynamic keys) | null |
| `database.postgres.connection.*.source` | enum: env \| file \| exec \| store | null |
| `database.postgres.connection.*.id` | string | null |
| `database.postgres.connection.*.provider` | string | null |
| `database.postgres.ownership` | enum: state-directory \| installation \| null | null |
| `database.postgres.recoveryCaptures` | enum: portable \| server \| null | null |
| `database.postgres.schemaPrefix` | string \| null | null |

## desktop

| Option | Type | Default |
| --- | --- | --- |
| `desktop` | object \| null | null |
| `desktop.host` | object \| null | null |
| `desktop.host.enabled` | boolean | null |
| `desktop.host.managed` | boolean \| null | null |
| `desktop.host.passwordFile` | string \| null | null |
| `desktop.host.port` | integer \| null | null |

## diagnostics

| Option | Type | Default |
| --- | --- | --- |
| `diagnostics` | object \| null | null |
| `diagnostics.cacheTrace` | object \| null | null |
| `diagnostics.cacheTrace.enabled` | boolean \| null | null |
| `diagnostics.enabled` | boolean \| null | null |
| `diagnostics.flags` | list of string \| null | null |
| `diagnostics.otel` | object \| null | null |
| `diagnostics.otel.captureContent` | boolean \| null | null |
| `diagnostics.otel.enabled` | boolean \| null | null |
| `diagnostics.otel.endpoint` | string \| null | null |
| `diagnostics.otel.flushIntervalMs` | integer \| null | null |
| `diagnostics.otel.headers` | map of string \| null | null |
| `diagnostics.otel.logs` | boolean \| null | null |
| `diagnostics.otel.logsEndpoint` | string \| null | null |
| `diagnostics.otel.logsExporter` | enum: otlp \| enum: stdout \| enum: both \| null | null |
| `diagnostics.otel.metricNamePrefix` | string \| null | null |
| `diagnostics.otel.metrics` | boolean \| null | null |
| `diagnostics.otel.metricsEndpoint` | string \| null | null |
| `diagnostics.otel.protocol` | enum: http/protobuf \| null | null |
| `diagnostics.otel.sampleRate` | number \| null | null |
| `diagnostics.otel.serviceName` | string \| null | null |
| `diagnostics.otel.traces` | boolean \| null | null |
| `diagnostics.otel.tracesEndpoint` | string \| null | null |

## discovery

| Option | Type | Default |
| --- | --- | --- |
| `discovery` | object \| null | null |
| `discovery.mdns` | object \| null | null |
| `discovery.mdns.mode` | enum: off \| minimal \| full \| null | null |
| `discovery.wideArea` | object \| null | null |
| `discovery.wideArea.domain` | string \| null | null |

## env

| Option | Type | Default |
| --- | --- | --- |
| `env` | object \| null | null |
| `env.shellEnv` | object \| null | null |
| `env.shellEnv.enabled` | boolean \| null | null |
| `env.shellEnv.timeoutMs` | integer \| null | null |
| `env.vars` | map of string \| null | null |

## gateway

| Option | Type | Default |
| --- | --- | --- |
| `gateway` | object \| null | null |
| `gateway.allowRealIpFallback` | boolean \| null | null |
| `gateway.auth` | object \| null | null |
| `gateway.auth.allowTailscale` | boolean \| null | null |
| `gateway.auth.identityScopes` | map of list of enum: operator.admin \| operator.read \| operator.write \| operator.cron \| operator.sessions.read \| operator.session-share.read \| operator.session-share.steer \| operator.sessions.write \| operator.approvals \| operator.questions \| operator.pairing \| operator.talk \| operator.talk.secrets \| null | null |
| `gateway.auth.mode` | enum: none \| enum: token \| enum: password \| enum: trusted-proxy \| null | null |
| `gateway.auth.password` | string \| object \| null (dynamic keys) | null |
| `gateway.auth.password.*.source` | enum: env \| file \| exec \| store | null |
| `gateway.auth.password.*.id` | string | null |
| `gateway.auth.password.*.provider` | string | null |
| `gateway.auth.rateLimit` | object \| null | null |
| `gateway.auth.rateLimit.exemptLoopback` | boolean \| null | null |
| `gateway.auth.rateLimit.lockoutMs` | number \| null | null |
| `gateway.auth.rateLimit.maxAttempts` | number \| null | null |
| `gateway.auth.rateLimit.windowMs` | number \| null | null |
| `gateway.auth.token` | string \| object \| null (dynamic keys) | null |
| `gateway.auth.token.*.source` | enum: env \| file \| exec \| store | null |
| `gateway.auth.token.*.id` | string | null |
| `gateway.auth.token.*.provider` | string | null |
| `gateway.auth.trustedProxy` | object \| null | null |
| `gateway.auth.trustedProxy.allowLoopback` | boolean \| null | null |
| `gateway.auth.trustedProxy.allowUsers` | list of string \| null | null |
| `gateway.auth.trustedProxy.cloudflareAccessJwt` | object \| null | null |
| `gateway.auth.trustedProxy.cloudflareAccessJwt.audience` | string | null |
| `gateway.auth.trustedProxy.cloudflareAccessJwt.issuer` | string | null |
| `gateway.auth.trustedProxy.cloudflareAccessOidc` | object \| null | null |
| `gateway.auth.trustedProxy.cloudflareAccessOidc.githubAccountIdClaim` | string | null |
| `gateway.auth.trustedProxy.cloudflareAccessOidc.issuer` | string | null |
| `gateway.auth.trustedProxy.cloudflareAccessOidc.providerId` | string | null |
| `gateway.auth.trustedProxy.delegation` | object \| null | null |
| `gateway.auth.trustedProxy.delegation.credentialFile` | string | null |
| `gateway.auth.trustedProxy.deviceAutoApprove` | object \| null | null |
| `gateway.auth.trustedProxy.deviceAutoApprove.enabled` | boolean \| null | null |
| `gateway.auth.trustedProxy.deviceAutoApprove.scopes` | list of string \| null | null |
| `gateway.auth.trustedProxy.gitCoauthor` | object \| null | null |
| `gateway.auth.trustedProxy.gitCoauthor.emailHeader` | string | null |
| `gateway.auth.trustedProxy.gitCoauthor.emailVerifiedHeader` | string \| null | null |
| `gateway.auth.trustedProxy.gitCoauthor.nameHeader` | string | null |
| `gateway.auth.trustedProxy.narrowToDeviceGrant` | boolean \| null | null |
| `gateway.auth.trustedProxy.requiredHeaders` | list of string \| null | null |
| `gateway.auth.trustedProxy.userHeader` | string | null |
| `gateway.bind` | enum: auto \| enum: lan \| enum: loopback \| enum: custom \| enum: tailnet \| null | null |
| `gateway.cliAgents` | object \| null | null |
| `gateway.cliAgents.enabled` | boolean \| null | null |
| `gateway.controlUi` | object \| null | null |
| `gateway.controlUi.allowExternalEmbedUrls` | boolean \| null | null |
| `gateway.controlUi.allowedOrigins` | list of string \| null | null |
| `gateway.controlUi.automaticallyFetchFavicons` | boolean \| null | null |
| `gateway.controlUi.basePath` | string \| null | null |
| `gateway.controlUi.communityInvite` | boolean \| null | null |
| `gateway.controlUi.dangerouslyAllowHostHeaderOriginFallback` | boolean \| null | null |
| `gateway.controlUi.dangerouslyDisableDeviceAuth` | boolean \| null | null |
| `gateway.controlUi.embedSandbox` | enum: strict \| enum: scripts \| enum: trusted \| null | null |
| `gateway.controlUi.enabled` | boolean \| null | null |
| `gateway.controlUi.environment` | object \| null | null |
| `gateway.controlUi.environment.color` | enum: teal \| amber \| purple \| coral \| pink \| blue \| green \| red \| gray | null |
| `gateway.controlUi.environment.label` | string | null |
| `gateway.controlUi.experimental` | object \| null | null |
| `gateway.controlUi.experimental.chatBubbles` | boolean \| null | null |
| `gateway.controlUi.experimental.composerPredictions` | object \| null | null |
| `gateway.controlUi.experimental.composerPredictions.enabled` | boolean \| null | null |
| `gateway.controlUi.experimental.composerPredictions.model` | enum: utility \| conversation \| default \| null | null |
| `gateway.controlUi.experimental.customPlugins` | boolean \| null | null |
| `gateway.controlUi.experimental.templates` | boolean \| null | null |
| `gateway.controlUi.github` | object \| null | null |
| `gateway.controlUi.github.host` | string \| null | null |
| `gateway.controlUi.github.token` | string \| object \| null (dynamic keys) | null |
| `gateway.controlUi.github.token.*.source` | enum: env \| file \| exec \| store | null |
| `gateway.controlUi.github.token.*.id` | string | null |
| `gateway.controlUi.github.token.*.provider` | string | null |
| `gateway.controlUi.newSessionModelDefaults` | enum: last-used \| configured \| null | null |
| `gateway.controlUi.root` | string \| null | null |
| `gateway.controlUi.sessionObserver` | boolean \| null | null |
| `gateway.customBindHost` | string \| null | null |
| `gateway.github` | object \| null | null |
| `gateway.github.apiBaseUrl` | string \| null | null |
| `gateway.github.host` | string \| null | null |
| `gateway.http` | object \| null | null |
| `gateway.http.endpoints` | object \| null | null |
| `gateway.http.endpoints.chatCompletions` | object \| null | null |
| `gateway.http.endpoints.chatCompletions.enabled` | boolean \| null | null |
| `gateway.http.endpoints.chatCompletions.images` | object \| null | null |
| `gateway.http.endpoints.chatCompletions.images.allowUrl` | boolean \| null | null |
| `gateway.http.endpoints.chatCompletions.images.allowedMimes` | list of string \| null | null |
| `gateway.http.endpoints.chatCompletions.images.maxBytes` | integer \| null | null |
| `gateway.http.endpoints.chatCompletions.images.maxRedirects` | integer \| null | null |
| `gateway.http.endpoints.chatCompletions.images.timeoutMs` | integer \| null | null |
| `gateway.http.endpoints.chatCompletions.images.urlAllowlist` | list of string \| null | null |
| `gateway.http.endpoints.responses` | object \| null | null |
| `gateway.http.endpoints.responses.enabled` | boolean \| null | null |
| `gateway.http.endpoints.responses.files` | object \| null | null |
| `gateway.http.endpoints.responses.files.allowUrl` | boolean \| null | null |
| `gateway.http.endpoints.responses.files.allowedMimes` | list of string \| null | null |
| `gateway.http.endpoints.responses.files.maxBytes` | integer \| null | null |
| `gateway.http.endpoints.responses.files.maxChars` | integer \| null | null |
| `gateway.http.endpoints.responses.files.maxRedirects` | integer \| null | null |
| `gateway.http.endpoints.responses.files.pdf` | object \| null | null |
| `gateway.http.endpoints.responses.files.pdf.maxPages` | integer \| null | null |
| `gateway.http.endpoints.responses.files.pdf.maxPixels` | integer \| null | null |
| `gateway.http.endpoints.responses.files.pdf.minTextChars` | integer \| null | null |
| `gateway.http.endpoints.responses.files.timeoutMs` | integer \| null | null |
| `gateway.http.endpoints.responses.files.urlAllowlist` | list of string \| null | null |
| `gateway.http.endpoints.responses.images` | object \| null | null |
| `gateway.http.endpoints.responses.images.allowUrl` | boolean \| null | null |
| `gateway.http.endpoints.responses.images.allowedMimes` | list of string \| null | null |
| `gateway.http.endpoints.responses.images.maxBytes` | integer \| null | null |
| `gateway.http.endpoints.responses.images.maxRedirects` | integer \| null | null |
| `gateway.http.endpoints.responses.images.timeoutMs` | integer \| null | null |
| `gateway.http.endpoints.responses.images.urlAllowlist` | list of string \| null | null |
| `gateway.http.endpoints.responses.maxUrlParts` | integer \| null | null |
| `gateway.http.securityHeaders` | object \| null | null |
| `gateway.http.securityHeaders.strictTransportSecurity` | string \| t.enum [ false ] \| null | null |
| `gateway.mode` | enum: local \| enum: remote \| null | null |
| `gateway.nodes` | object \| null | null |
| `gateway.nodes.allowSkills` | boolean \| null | null |
| `gateway.nodes.browser` | object \| null | null |
| `gateway.nodes.browser.mode` | enum: auto \| enum: manual \| enum: off \| null | null |
| `gateway.nodes.browser.node` | string \| null | null |
| `gateway.nodes.commands` | object \| null | null |
| `gateway.nodes.commands.allow` | list of string \| null | null |
| `gateway.nodes.commands.deny` | list of string \| null | null |
| `gateway.nodes.pairing` | object \| null | null |
| `gateway.nodes.pairing.autoApproveCidrs` | list of string \| null | null |
| `gateway.nodes.pairing.autoApproveLocal` | boolean \| null | null |
| `gateway.nodes.pairing.sshVerify` | boolean \| object \| null (dynamic keys) | null |
| `gateway.nodes.pairing.sshVerify.*.cidrs` | list of string \| null | null |
| `gateway.nodes.pairing.sshVerify.*.identity` | string \| null | null |
| `gateway.nodes.pairing.sshVerify.*.timeoutMs` | integer \| null | null |
| `gateway.nodes.pairing.sshVerify.*.user` | string \| null | null |
| `gateway.nodes.pluginTools` | object \| null | null |
| `gateway.nodes.pluginTools.enabled` | boolean \| null | null |
| `gateway.openclawId` | object \| null | null |
| `gateway.openclawId.clientId` | string \| null | null |
| `gateway.openclawId.discoveryUrl` | string \| null | null |
| `gateway.openclawId.enabled` | boolean \| null | null |
| `gateway.openclawId.issuerUrl` | string \| null | null |
| `gateway.openclawId.loaderDomain` | string \| null | null |
| `gateway.openclawId.memberDeviceInactivityDays` | integer \| null | null |
| `gateway.openclawId.ownerDeviceInactivityDays` | integer \| null | null |
| `gateway.openclawId.relayUrl` | string \| null | null |
| `gateway.port` | integer \| null | null |
| `gateway.portals` | object \| null | null |
| `gateway.portals.ingress` | object \| null | null |
| `gateway.portals.ingress.domain` | string | null |
| `gateway.portals.ingress.port` | integer | null |
| `gateway.projects` | object \| null | null |
| `gateway.projects.defaultRepository` | object \| null | null |
| `gateway.projects.defaultRepository.ref` | string \| null | null |
| `gateway.projects.defaultRepository.url` | string | null |
| `gateway.projects.nativeGitHubSearch` | boolean \| null | null |
| `gateway.publicOrigin` | string \| null | null |
| `gateway.push` | object \| null | null |
| `gateway.push.apns` | object \| null | null |
| `gateway.push.apns.relay` | object \| null | null |
| `gateway.push.apns.relay.baseUrl` | string \| null | null |
| `gateway.push.apns.relay.timeoutMs` | integer \| null | null |
| `gateway.reload` | object \| null | null |
| `gateway.reload.mode` | enum: off \| enum: hybrid \| null | null |
| `gateway.remote` | object \| null | null |
| `gateway.remote.edgeAuth` | map of string \| object \| null (dynamic keys) | null |
| `gateway.remote.edgeAuth.*.source` | enum: env \| file \| exec \| store | null |
| `gateway.remote.edgeAuth.*.id` | string | null |
| `gateway.remote.edgeAuth.*.provider` | string | null |
| `gateway.remote.password` | string \| object \| null (dynamic keys) | null |
| `gateway.remote.password.*.source` | enum: env \| file \| exec \| store | null |
| `gateway.remote.password.*.id` | string | null |
| `gateway.remote.password.*.provider` | string | null |
| `gateway.remote.remotePort` | integer \| null | null |
| `gateway.remote.sshHostKeyPolicy` | enum: strict \| enum: openssh \| null | null |
| `gateway.remote.sshIdentity` | string \| null | null |
| `gateway.remote.sshTarget` | string \| null | null |
| `gateway.remote.tlsFingerprint` | string \| null | null |
| `gateway.remote.token` | string \| object \| null (dynamic keys) | null |
| `gateway.remote.token.*.source` | enum: env \| file \| exec \| store | null |
| `gateway.remote.token.*.id` | string | null |
| `gateway.remote.token.*.provider` | string | null |
| `gateway.remote.transport` | enum: ssh \| enum: direct \| null | null |
| `gateway.remote.url` | string \| null | null |
| `gateway.repositoryIntegration` | string \| null | null |
| `gateway.resources` | object \| null | null |
| `gateway.resources.memoryBudgetMiB` | integer \| null | null |
| `gateway.resources.profile` | enum: auto \| standard \| lean \| null | null |
| `gateway.roles` | object \| null | null |
| `gateway.roles.assignments` | object \| null | null |
| `gateway.roles.assignments.byGithubLogin` | map of string \| null | null |
| `gateway.roles.default` | string \| null | null |
| `gateway.roles.definitions` | map of object (dynamic keys) | null |
| `gateway.roles.definitions.*.accessPolicyPlugin` | string \| null | null |
| `gateway.roles.definitions.*.accessPrograms` | object \| null | null |
| `gateway.roles.definitions.*.accessPrograms.cyber` | anything | null |
| `gateway.roles.definitions.*.agents` | enum: * \| anything | null |
| `gateway.roles.definitions.*.modelPolicy` | object \| null | null |
| `gateway.roles.definitions.*.modelPolicy.allow` | list of string \| null | null |
| `gateway.roles.definitions.*.modelPolicy.deny` | list of string \| null | null |
| `gateway.roles.definitions.*.modelPolicy.sourceAgent` | anything \| null | null |
| `gateway.roles.definitions.*.projects` | enum: * \| anything \| null | null |
| `gateway.roles.definitions.*.sandbox` | enum: inherit \| required \| null | null |
| `gateway.roles.definitions.*.scopes` | anything | null |
| `gateway.roles.definitions.*.sessions` | object | null |
| `gateway.roles.definitions.*.sessions.invitedAlsoAllow` | anything \| null | null |
| `gateway.roles.definitions.*.sessions.invitedPermission` | enum: read-only \| guarded \| workspace \| full \| null | null |
| `gateway.roles.definitions.*.sessions.invitedTools` | anything \| null | null |
| `gateway.roles.definitions.*.sessions.maxInvitedAccess` | enum: read \| suggest \| send \| null | null |
| `gateway.roles.definitions.*.sessions.others` | enum: none \| invited \| view \| suggest \| write | null |
| `gateway.roles.definitions.*.workerProfiles` | anything \| null | null |
| `gateway.sessionControl` | object \| null | null |
| `gateway.sessionControl.publicationReadEnabled` | boolean \| null | null |
| `gateway.sessionControl.publicationWriteEnabled` | boolean \| null | null |
| `gateway.sessionControl.steeringEnabled` | boolean \| null | null |
| `gateway.tailscale` | object \| null | null |
| `gateway.tailscale.mode` | enum: off \| enum: serve \| enum: funnel \| null | null |
| `gateway.tailscale.preserveFunnel` | boolean \| null | null |
| `gateway.terminal` | object \| null | null |
| `gateway.terminal.detachedSessionTimeoutSeconds` | integer \| null | null |
| `gateway.terminal.enabled` | boolean \| null | null |
| `gateway.terminal.shell` | string \| null | null |
| `gateway.tls` | object \| null | null |
| `gateway.tls.autoGenerate` | boolean \| null | null |
| `gateway.tls.caPath` | string \| null | null |
| `gateway.tls.certPath` | string \| null | null |
| `gateway.tls.enabled` | boolean \| null | null |
| `gateway.tls.keyPath` | string \| null | null |
| `gateway.tools` | object \| null | null |
| `gateway.tools.allow` | list of string \| null | null |
| `gateway.tools.deny` | list of string \| null | null |
| `gateway.trustedProxies` | list of string \| null | null |
| `gateway.uploads` | object \| null | null |
| `gateway.uploads.enabled` | boolean \| null | null |

## hooks

| Option | Type | Default |
| --- | --- | --- |
| `hooks` | object \| null | null |
| `hooks.allowRequestSessionKey` | boolean \| null | null |
| `hooks.allowedAgentIds` | list of string \| null | null |
| `hooks.allowedSessionKeyPrefixes` | list of string \| null | null |
| `hooks.defaultSessionKey` | string \| null | null |
| `hooks.enabled` | boolean \| null | null |
| `hooks.gmail` | object \| null | null |
| `hooks.gmail.account` | string \| null | null |
| `hooks.gmail.allowUnsafeExternalContent` | boolean \| null | null |
| `hooks.gmail.hookUrl` | string \| null | null |
| `hooks.gmail.includeBody` | boolean \| null | null |
| `hooks.gmail.label` | string \| null | null |
| `hooks.gmail.maxBytes` | integer \| null | null |
| `hooks.gmail.model` | string \| null | null |
| `hooks.gmail.pushToken` | string \| null | null |
| `hooks.gmail.renewEveryMinutes` | integer \| null | null |
| `hooks.gmail.serve` | object \| null | null |
| `hooks.gmail.serve.bind` | string \| null | null |
| `hooks.gmail.serve.path` | string \| null | null |
| `hooks.gmail.serve.port` | integer \| null | null |
| `hooks.gmail.subscription` | string \| null | null |
| `hooks.gmail.tailscale` | object \| null | null |
| `hooks.gmail.tailscale.mode` | enum: off \| enum: serve \| enum: funnel \| null | null |
| `hooks.gmail.tailscale.path` | string \| null | null |
| `hooks.gmail.tailscale.target` | string \| null | null |
| `hooks.gmail.thinking` | enum: off \| enum: minimal \| enum: low \| enum: medium \| enum: high \| null | null |
| `hooks.gmail.topic` | string \| null | null |
| `hooks.internal` | object \| null | null |
| `hooks.internal.enabled` | boolean \| null | null |
| `hooks.internal.entries` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `hooks.internal.entries.*.enabled` | boolean \| null | null |
| `hooks.internal.entries.*.env` | map of string \| null | null |
| `hooks.internal.load` | object \| null | null |
| `hooks.internal.load.extraDirs` | list of string \| null | null |
| `hooks.mappings` | list of object \| null (dynamic keys) | null |
| `hooks.mappings.*.action` | enum: wake \| enum: agent \| null | null |
| `hooks.mappings.*.agentId` | string \| null | null |
| `hooks.mappings.*.allowUnsafeExternalContent` | boolean \| null | null |
| `hooks.mappings.*.channel` | string \| null | null |
| `hooks.mappings.*.deliver` | boolean \| null | null |
| `hooks.mappings.*.forEach` | string \| null | null |
| `hooks.mappings.*.id` | string \| null | null |
| `hooks.mappings.*.match` | object \| null | null |
| `hooks.mappings.*.match.path` | string \| null | null |
| `hooks.mappings.*.match.source` | string \| null | null |
| `hooks.mappings.*.messageTemplate` | string \| null | null |
| `hooks.mappings.*.model` | string \| null | null |
| `hooks.mappings.*.name` | string \| null | null |
| `hooks.mappings.*.sessionKey` | string \| null | null |
| `hooks.mappings.*.sessionMode` | enum: isolated \| enum: persistent \| null | null |
| `hooks.mappings.*.textTemplate` | string \| null | null |
| `hooks.mappings.*.thinking` | string \| null | null |
| `hooks.mappings.*.timeoutSeconds` | integer \| null | null |
| `hooks.mappings.*.to` | string \| null | null |
| `hooks.mappings.*.transform` | object \| null | null |
| `hooks.mappings.*.transform.export` | string \| null | null |
| `hooks.mappings.*.transform.module` | string | null |
| `hooks.mappings.*.wakeMode` | enum: now \| enum: next-heartbeat \| null | null |
| `hooks.path` | string \| null | null |
| `hooks.presets` | list of string \| null | null |
| `hooks.token` | string \| null | null |
| `hooks.transformsDir` | string \| null | null |

## logging

| Option | Type | Default |
| --- | --- | --- |
| `logging` | object \| null | null |
| `logging.audit` | object \| null | null |
| `logging.audit.enabled` | boolean \| null | null |
| `logging.audit.executionIdentity` | boolean \| null | null |
| `logging.audit.messages` | enum: off \| enum: direct \| enum: all \| null | null |
| `logging.consoleLevel` | enum: silent \| enum: fatal \| enum: error \| enum: warn \| enum: info \| enum: debug \| enum: trace \| null | null |
| `logging.consoleStyle` | enum: pretty \| enum: json \| null | null |
| `logging.file` | string \| null | null |
| `logging.level` | enum: silent \| enum: fatal \| enum: error \| enum: warn \| enum: info \| enum: debug \| enum: trace \| null | null |
| `logging.maxFileBytes` | integer \| null | null |
| `logging.redactPatterns` | list of string \| null | null |

## mcp

| Option | Type | Default |
| --- | --- | --- |
| `mcp` | object \| null | null |
| `mcp.apps` | object \| null | null |
| `mcp.apps.enabled` | boolean \| null | null |
| `mcp.apps.sandboxOrigin` | string \| null | null |
| `mcp.apps.sandboxPort` | integer \| null | null |
| `mcp.servers` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `mcp.servers.*.args` | list of string \| null | null |
| `mcp.servers.*.auth` | enum: oauth \| null | null |
| `mcp.servers.*.clientCert` | string \| null | null |
| `mcp.servers.*.clientKey` | string \| null | null |
| `mcp.servers.*.codex` | object \| null | null |
| `mcp.servers.*.codex.agents` | list of string \| null | null |
| `mcp.servers.*.codex.defaultToolsApprovalMode` | enum: auto \| prompt \| approve \| null | null |
| `mcp.servers.*.command` | string \| null | null |
| `mcp.servers.*.connectionTimeoutMs` | number \| null | null |
| `mcp.servers.*.cwd` | string \| null | null |
| `mcp.servers.*.enabled` | boolean \| null | null |
| `mcp.servers.*.env` | map of string \| number \| boolean \| null | null |
| `mcp.servers.*.headers` | map of string \| number \| boolean \| null | null |
| `mcp.servers.*.oauth` | object \| null | null |
| `mcp.servers.*.oauth.authProfileId` | string \| null | null |
| `mcp.servers.*.oauth.clientMetadataUrl` | string \| null | null |
| `mcp.servers.*.oauth.identity` | enum: shared \| per-requester \| null | null |
| `mcp.servers.*.oauth.redirectUrl` | string \| null | null |
| `mcp.servers.*.oauth.scope` | string \| null | null |
| `mcp.servers.*.requestTimeoutMs` | number \| null | null |
| `mcp.servers.*.sslVerify` | boolean \| null | null |
| `mcp.servers.*.supportsParallelToolCalls` | boolean \| null | null |
| `mcp.servers.*.toolFilter` | object \| null | null |
| `mcp.servers.*.toolFilter.exclude` | list of string \| null | null |
| `mcp.servers.*.toolFilter.include` | list of string \| null | null |
| `mcp.servers.*.transport` | enum: stdio \| enum: sse \| enum: streamable-http \| null | null |
| `mcp.servers.*.url` | string \| null | null |
| `mcp.sessionIdleTtlMs` | number \| null | null |

## memory

| Option | Type | Default |
| --- | --- | --- |
| `memory` | object \| null | null |
| `memory.citations` | enum: auto \| enum: on \| enum: off \| null | null |
| `memory.search` | object \| null | null |
| `memory.search.cache` | object \| null | null |
| `memory.search.cache.enabled` | boolean \| null | null |
| `memory.search.documentInputType` | string \| null | null |
| `memory.search.enabled` | boolean \| null | null |
| `memory.search.experimental` | object \| null | null |
| `memory.search.experimental.sessionMemory` | boolean \| null | null |
| `memory.search.extraPaths` | list of string \| object \| null (dynamic keys) | null |
| `memory.search.extraPaths.*.evergreen` | boolean \| null | null |
| `memory.search.extraPaths.*.path` | string | null |
| `memory.search.extraPaths.*.pattern` | string \| null | null |
| `memory.search.fallback` | string \| null | null |
| `memory.search.inputFormat` | object \| null | null |
| `memory.search.inputFormat.document` | string | null |
| `memory.search.inputFormat.query` | string | null |
| `memory.search.inputType` | string \| null | null |
| `memory.search.local` | object \| null | null |
| `memory.search.local.modelPath` | string \| null | null |
| `memory.search.model` | string \| null | null |
| `memory.search.multimodal` | object \| null | null |
| `memory.search.multimodal.allowPartial` | boolean \| null | null |
| `memory.search.multimodal.enabled` | boolean \| null | null |
| `memory.search.multimodal.maxFileBytes` | integer \| null | null |
| `memory.search.multimodal.modalities` | list of enum: image \| enum: audio \| enum: all \| null | null |
| `memory.search.outputDimensionality` | integer \| null | null |
| `memory.search.provider` | string \| null | null |
| `memory.search.query` | object \| null | null |
| `memory.search.query.maxResults` | integer \| null | null |
| `memory.search.query.minScore` | number \| null | null |
| `memory.search.queryInputType` | string \| null | null |
| `memory.search.queryInstruction` | string \| null | null |
| `memory.search.rememberAcrossConversations` | boolean \| null | null |
| `memory.search.remote` | object \| null | null |
| `memory.search.remote.apiKey` | string \| object \| null (dynamic keys) | null |
| `memory.search.remote.apiKey.*.source` | enum: env \| file \| exec \| store | null |
| `memory.search.remote.apiKey.*.id` | string | null |
| `memory.search.remote.apiKey.*.provider` | string | null |
| `memory.search.remote.baseUrl` | string \| null | null |
| `memory.search.remote.batch` | object \| null | null |
| `memory.search.remote.batch.enabled` | boolean \| null | null |
| `memory.search.remote.headers` | map of string \| null | null |
| `memory.search.sources` | list of enum: memory \| enum: sessions \| null | null |
| `memory.search.store` | object \| null | null |
| `memory.search.store.fts` | object \| null | null |
| `memory.search.store.fts.tokenizer` | enum: unicode61 \| enum: trigram \| null | null |
| `memory.search.store.vector` | object \| null | null |
| `memory.search.store.vector.enabled` | boolean \| null | null |
| `memory.search.store.vector.extensionPath` | string \| null | null |

## messages

| Option | Type | Default |
| --- | --- | --- |
| `messages` | object \| null | null |
| `messages.ackReaction` | string \| null | null |
| `messages.ackReactionScope` | enum: group-mentions \| group-all \| direct \| all \| off \| none \| null | null |
| `messages.groupChat` | object \| null | null |
| `messages.groupChat.historyLimit` | integer \| null | null |
| `messages.groupChat.mentionPatterns` | list of string \| null | null |
| `messages.groupChat.unmentionedInbound` | enum: user_request \| room_event \| null | null |
| `messages.groupChat.visibleReplies` | enum: automatic \| message_tool \| boolean \| null | null |
| `messages.inbound` | object \| null | null |
| `messages.inbound.byChannel` | map of integer \| null | null |
| `messages.inbound.debounceMs` | integer \| null | null |
| `messages.queue` | object \| null | null |
| `messages.queue.allowCollaborativeSteering` | boolean \| null | null |
| `messages.queue.byChannel` | map of enum: steer \| enum: followup \| enum: collect \| enum: interrupt \| null | null |
| `messages.queue.cap` | integer \| null | null |
| `messages.queue.collaborativeSteeringFallback` | enum: queue \| reject \| null | null |
| `messages.queue.debounceMsByChannel` | map of integer \| null | null |
| `messages.queue.drop` | enum: old \| enum: new \| enum: summarize \| null | null |
| `messages.queue.mode` | enum: steer \| enum: followup \| enum: collect \| enum: interrupt \| null | null |
| `messages.responsePrefix` | string \| null | null |
| `messages.responseUsage` | enum: on \| off \| tokens \| full \| map of enum: on \| off \| tokens \| full \| null | null |
| `messages.statusReactions` | object \| null | null |
| `messages.statusReactions.enabled` | boolean \| null | null |
| `messages.usageTemplate` | string \| map of anything \| null | null |
| `messages.visibleReplies` | enum: automatic \| message_tool \| boolean \| null | null |

## meta

| Option | Type | Default |
| --- | --- | --- |
| `meta` | object \| null | null |
| `meta.lastTouchedVersion` | string \| null | null |
| `meta.migrations` | object \| null | null |
| `meta.migrations.modelPolicyAllowlist` | t.enum [ true ] \| null | null |
| `meta.migrations.skillLibraryToolSplit` | t.enum [ true ] \| null | null |
| `meta.migrations.skillWorkshopPlugin` | t.enum [ true ] \| null | null |
| `meta.migrations.utilityModelSeparation` | t.enum [ true ] \| null | null |
| `meta.migrations.webhookListeners` | t.enum [ true ] \| map of list of list of string \| null | null |

## models

| Option | Type | Default |
| --- | --- | --- |
| `models` | object \| null | null |
| `models.catalogRefresh` | object \| null | null |
| `models.catalogRefresh.enabled` | boolean \| null | null |
| `models.catalogRefresh.url` | string \| null | null |
| `models.mode` | enum: merge \| enum: replace \| null | null |
| `models.providers` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `models.providers.*.agentRuntime` | object \| null | null |
| `models.providers.*.agentRuntime.id` | string \| null | null |
| `models.providers.*.api` | enum: openai-completions \| openai-responses \| openai-chatgpt-responses \| anthropic-messages \| google-generative-ai \| google-interactions \| google-vertex \| github-copilot \| bedrock-converse-stream \| ollama \| pi-messages \| azure-openai-responses \| null | null |
| `models.providers.*.apiKey` | string \| object \| null (dynamic keys) | null |
| `models.providers.*.apiKey.*.source` | enum: env \| file \| exec \| store | null |
| `models.providers.*.apiKey.*.id` | string | null |
| `models.providers.*.apiKey.*.provider` | string | null |
| `models.providers.*.auth` | enum: api-key \| enum: aws-sdk \| enum: oauth \| enum: token \| enum: none \| enum: native-command \| null | null |
| `models.providers.*.authHeader` | boolean \| null | null |
| `models.providers.*.baseUrl` | string \| null | null |
| `models.providers.*.headers` | map of string \| object \| null (dynamic keys) | null |
| `models.providers.*.headers.*.source` | enum: env \| file \| exec \| store | null |
| `models.providers.*.headers.*.id` | string | null |
| `models.providers.*.headers.*.provider` | string | null |
| `models.providers.*.icon` | object \| null | null |
| `models.providers.*.icon.source` | enum: file \| url \| builtin | null |
| `models.providers.*.icon.name` | string \| null | null |
| `models.providers.*.icon.path` | string \| null | null |
| `models.providers.*.icon.url` | string \| null | null |
| `models.providers.*.injectNumCtxForOpenAICompat` | boolean \| null | null |
| `models.providers.*.localService` | object \| null | null |
| `models.providers.*.localService.args` | list of string \| null | null |
| `models.providers.*.localService.command` | string | null |
| `models.providers.*.localService.cwd` | string \| null | null |
| `models.providers.*.localService.env` | map of string \| null | null |
| `models.providers.*.localService.healthUrl` | string \| null | null |
| `models.providers.*.localService.idleStopMs` | integer \| null | null |
| `models.providers.*.localService.readyTimeoutMs` | integer \| null | null |
| `models.providers.*.maxTokens` | number \| null | null |
| `models.providers.*.models` | list of object \| null (dynamic keys) | null |
| `models.providers.*.models.*.agentRuntime` | object \| null | null |
| `models.providers.*.models.*.agentRuntime.id` | string \| null | null |
| `models.providers.*.models.*.api` | enum: openai-completions \| openai-responses \| openai-chatgpt-responses \| anthropic-messages \| google-generative-ai \| google-interactions \| google-vertex \| github-copilot \| bedrock-converse-stream \| ollama \| pi-messages \| azure-openai-responses \| null | null |
| `models.providers.*.models.*.baseUrl` | string \| null | null |
| `models.providers.*.models.*.compat` | object \| null | null |
| `models.providers.*.models.*.compat.adaptiveThinking` | boolean \| null | null |
| `models.providers.*.models.*.compat.cacheControlFormat` | enum: anthropic \| null | null |
| `models.providers.*.models.*.compat.cacheControlSharedSystem` | boolean \| null | null |
| `models.providers.*.models.*.compat.cacheControlSystemOnly` | boolean \| null | null |
| `models.providers.*.models.*.compat.cachesInstructions` | boolean \| null | null |
| `models.providers.*.models.*.compat.codeMode` | enum: preferred \| capable \| null | null |
| `models.providers.*.models.*.compat.defaultThinkingLevel` | string \| null | null |
| `models.providers.*.models.*.compat.emitsDsmlToolCalls` | boolean \| null | null |
| `models.providers.*.models.*.compat.maxTokensField` | enum: max_completion_tokens \| enum: max_tokens \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting` | object \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.allow_fallbacks` | boolean \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.data_collection` | enum: deny \| allow \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.enforce_distillable_text` | boolean \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.ignore` | list of string \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.max_price` | object \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.max_price.audio` | number \| string \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.max_price.completion` | number \| string \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.max_price.image` | number \| string \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.max_price.prompt` | number \| string \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.max_price.request` | number \| string \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.only` | list of string \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.order` | list of string \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.preferred_max_latency` | number \| object \| null (dynamic keys) | null |
| `models.providers.*.models.*.compat.openRouterRouting.preferred_max_latency.*.p50` | number \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.preferred_max_latency.*.p75` | number \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.preferred_max_latency.*.p90` | number \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.preferred_max_latency.*.p99` | number \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.preferred_min_throughput` | number \| object \| null (dynamic keys) | null |
| `models.providers.*.models.*.compat.openRouterRouting.preferred_min_throughput.*.p50` | number \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.preferred_min_throughput.*.p75` | number \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.preferred_min_throughput.*.p90` | number \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.preferred_min_throughput.*.p99` | number \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.quantizations` | list of string \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.require_parameters` | boolean \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.sort` | string \| object \| null (dynamic keys) | null |
| `models.providers.*.models.*.compat.openRouterRouting.sort.*.by` | string \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.sort.*.partition` | string \| null | null |
| `models.providers.*.models.*.compat.openRouterRouting.zdr` | boolean \| null | null |
| `models.providers.*.models.*.compat.reasoningEffortMap` | map of string \| null | null |
| `models.providers.*.models.*.compat.requiresAssistantAfterToolResult` | boolean \| null | null |
| `models.providers.*.models.*.compat.requiresNonEmptyUserOrAssistantMessage` | boolean \| null | null |
| `models.providers.*.models.*.compat.requiresOpenAiAnthropicToolPayload` | boolean \| null | null |
| `models.providers.*.models.*.compat.requiresReasoningContentOnAssistantMessages` | boolean \| null | null |
| `models.providers.*.models.*.compat.requiresStringContent` | boolean \| null | null |
| `models.providers.*.models.*.compat.requiresThinkingAsText` | boolean \| null | null |
| `models.providers.*.models.*.compat.requiresToolResultName` | boolean \| null | null |
| `models.providers.*.models.*.compat.requiresTypedUnionBranches` | boolean \| null | null |
| `models.providers.*.models.*.compat.seedField` | enum: seed \| enum: random_seed \| null | null |
| `models.providers.*.models.*.compat.sendSessionAffinityHeaders` | boolean \| null | null |
| `models.providers.*.models.*.compat.sendSessionIdHeader` | boolean \| null | null |
| `models.providers.*.models.*.compat.strictMessageKeys` | boolean \| null | null |
| `models.providers.*.models.*.compat.supportedReasoningEfforts` | list of string \| null | null |
| `models.providers.*.models.*.compat.supportsDeveloperRole` | boolean \| null | null |
| `models.providers.*.models.*.compat.supportsEagerToolInputStreaming` | boolean \| null | null |
| `models.providers.*.models.*.compat.supportsInstructions` | boolean \| null | null |
| `models.providers.*.models.*.compat.supportsJsonSchemaResponseFormat` | boolean \| null | null |
| `models.providers.*.models.*.compat.supportsLongCacheRetention` | boolean \| null | null |
| `models.providers.*.models.*.compat.supportsPromptCacheKey` | boolean \| null | null |
| `models.providers.*.models.*.compat.supportsReasoningEffort` | boolean \| null | null |
| `models.providers.*.models.*.compat.supportsResponsesContinuation` | boolean \| null | null |
| `models.providers.*.models.*.compat.supportsStore` | boolean \| null | null |
| `models.providers.*.models.*.compat.supportsStrictMode` | boolean \| null | null |
| `models.providers.*.models.*.compat.supportsTemperature` | boolean \| null | null |
| `models.providers.*.models.*.compat.supportsTools` | boolean \| null | null |
| `models.providers.*.models.*.compat.supportsUsageInStreaming` | boolean \| null | null |
| `models.providers.*.models.*.compat.thinkingFormat` | enum: openai \| openrouter \| deepseek \| together \| qwen \| qwen-chat-template \| zai \| null | null |
| `models.providers.*.models.*.compat.thinkingLevelLabels` | map of string \| null | null |
| `models.providers.*.models.*.compat.thinkingLevels` | list of string \| null | null |
| `models.providers.*.models.*.compat.thinkingRequired` | boolean \| null | null |
| `models.providers.*.models.*.compat.toolCallArgumentsEncoding` | string \| null | null |
| `models.providers.*.models.*.compat.toolSchemaProfile` | string \| null | null |
| `models.providers.*.models.*.compat.unsupportedToolSchemaKeywords` | list of string \| null | null |
| `models.providers.*.models.*.compat.vercelGatewayRouting` | object \| null | null |
| `models.providers.*.models.*.compat.vercelGatewayRouting.only` | list of string \| null | null |
| `models.providers.*.models.*.compat.vercelGatewayRouting.order` | list of string \| null | null |
| `models.providers.*.models.*.compat.visibleReasoningDetailTypes` | list of string \| null | null |
| `models.providers.*.models.*.compat.zaiToolStream` | boolean \| null | null |
| `models.providers.*.models.*.contextTokens` | integer \| null | null |
| `models.providers.*.models.*.contextWindow` | number \| null | null |
| `models.providers.*.models.*.cost` | object \| null | null |
| `models.providers.*.models.*.cost.cacheRead` | number \| null | null |
| `models.providers.*.models.*.cost.cacheWrite` | number \| null | null |
| `models.providers.*.models.*.cost.input` | number \| null | null |
| `models.providers.*.models.*.cost.output` | number \| null | null |
| `models.providers.*.models.*.cost.tieredPricing` | list of object \| null (dynamic keys) | null |
| `models.providers.*.models.*.cost.tieredPricing.*.cacheRead` | number | null |
| `models.providers.*.models.*.cost.tieredPricing.*.cacheWrite` | number | null |
| `models.providers.*.models.*.cost.tieredPricing.*.input` | number | null |
| `models.providers.*.models.*.cost.tieredPricing.*.output` | number | null |
| `models.providers.*.models.*.cost.tieredPricing.*.range` | list of anything | null |
| `models.providers.*.models.*.headers` | map of string \| null | null |
| `models.providers.*.models.*.id` | string | null |
| `models.providers.*.models.*.input` | list of enum: text \| enum: image \| enum: video \| enum: audio \| null | null |
| `models.providers.*.models.*.maxTokens` | number \| null | null |
| `models.providers.*.models.*.mediaInput` | object \| null | null |
| `models.providers.*.models.*.mediaInput.image` | object \| null | null |
| `models.providers.*.models.*.mediaInput.image.maxBytes` | integer \| null | null |
| `models.providers.*.models.*.mediaInput.image.maxPixels` | integer \| null | null |
| `models.providers.*.models.*.mediaInput.image.maxSidePx` | integer \| null | null |
| `models.providers.*.models.*.mediaInput.image.preferredSidePx` | integer \| null | null |
| `models.providers.*.models.*.mediaInput.image.tokenMode` | enum: tile \| enum: detail \| enum: provider \| null | null |
| `models.providers.*.models.*.metadataSource` | enum: models-add \| null | null |
| `models.providers.*.models.*.name` | string | null |
| `models.providers.*.models.*.params` | map of anything \| null | null |
| `models.providers.*.models.*.reasoning` | boolean \| null | null |
| `models.providers.*.models.*.responseModelEquivalent` | boolean \| null | null |
| `models.providers.*.models.*.thinkingLevelMap` | object \| null | null |
| `models.providers.*.models.*.thinkingLevelMap.high` | string \| null | null |
| `models.providers.*.models.*.thinkingLevelMap.low` | string \| null | null |
| `models.providers.*.models.*.thinkingLevelMap.max` | string \| null | null |
| `models.providers.*.models.*.thinkingLevelMap.medium` | string \| null | null |
| `models.providers.*.models.*.thinkingLevelMap.minimal` | string \| null | null |
| `models.providers.*.models.*.thinkingLevelMap.off` | string \| null | null |
| `models.providers.*.models.*.thinkingLevelMap.xhigh` | string \| null | null |
| `models.providers.*.name` | string \| null | null |
| `models.providers.*.params` | map of anything \| null | null |
| `models.providers.*.region` | string \| null | null |
| `models.providers.*.remote` | boolean \| null | null |
| `models.providers.*.request` | object \| null | null |
| `models.providers.*.request.allowPrivateNetwork` | boolean \| null | null |
| `models.providers.*.request.auth` | object \| object \| object \| null (dynamic keys) | null |
| `models.providers.*.request.auth.*.mode` | enum: provider-default | null |
| `models.providers.*.request.headers` | map of string \| object \| null (dynamic keys) | null |
| `models.providers.*.request.headers.*.source` | enum: env \| file \| exec \| store | null |
| `models.providers.*.request.headers.*.id` | string | null |
| `models.providers.*.request.headers.*.provider` | string | null |
| `models.providers.*.request.proxy` | object \| object \| null (dynamic keys) | null |
| `models.providers.*.request.proxy.*.mode` | enum: env-proxy | null |
| `models.providers.*.request.proxy.*.tls` | object \| null | null |
| `models.providers.*.request.proxy.*.tls.ca` | string \| object \| null (dynamic keys) | null |
| `models.providers.*.request.proxy.*.tls.ca.*.source` | enum: env \| file \| exec \| store | null |
| `models.providers.*.request.proxy.*.tls.ca.*.id` | string | null |
| `models.providers.*.request.proxy.*.tls.ca.*.provider` | string | null |
| `models.providers.*.request.proxy.*.tls.cert` | string \| object \| null (dynamic keys) | null |
| `models.providers.*.request.proxy.*.tls.cert.*.source` | enum: env \| file \| exec \| store | null |
| `models.providers.*.request.proxy.*.tls.cert.*.id` | string | null |
| `models.providers.*.request.proxy.*.tls.cert.*.provider` | string | null |
| `models.providers.*.request.proxy.*.tls.insecureSkipVerify` | boolean \| null | null |
| `models.providers.*.request.proxy.*.tls.key` | string \| object \| null (dynamic keys) | null |
| `models.providers.*.request.proxy.*.tls.key.*.source` | enum: env \| file \| exec \| store | null |
| `models.providers.*.request.proxy.*.tls.key.*.id` | string | null |
| `models.providers.*.request.proxy.*.tls.key.*.provider` | string | null |
| `models.providers.*.request.proxy.*.tls.passphrase` | string \| object \| null (dynamic keys) | null |
| `models.providers.*.request.proxy.*.tls.passphrase.*.source` | enum: env \| file \| exec \| store | null |
| `models.providers.*.request.proxy.*.tls.passphrase.*.id` | string | null |
| `models.providers.*.request.proxy.*.tls.passphrase.*.provider` | string | null |
| `models.providers.*.request.proxy.*.tls.serverName` | string \| null | null |
| `models.providers.*.request.tls` | object \| null | null |
| `models.providers.*.request.tls.ca` | string \| object \| null (dynamic keys) | null |
| `models.providers.*.request.tls.ca.*.source` | enum: env \| file \| exec \| store | null |
| `models.providers.*.request.tls.ca.*.id` | string | null |
| `models.providers.*.request.tls.ca.*.provider` | string | null |
| `models.providers.*.request.tls.cert` | string \| object \| null (dynamic keys) | null |
| `models.providers.*.request.tls.cert.*.source` | enum: env \| file \| exec \| store | null |
| `models.providers.*.request.tls.cert.*.id` | string | null |
| `models.providers.*.request.tls.cert.*.provider` | string | null |
| `models.providers.*.request.tls.insecureSkipVerify` | boolean \| null | null |
| `models.providers.*.request.tls.key` | string \| object \| null (dynamic keys) | null |
| `models.providers.*.request.tls.key.*.source` | enum: env \| file \| exec \| store | null |
| `models.providers.*.request.tls.key.*.id` | string | null |
| `models.providers.*.request.tls.key.*.provider` | string | null |
| `models.providers.*.request.tls.passphrase` | string \| object \| null (dynamic keys) | null |
| `models.providers.*.request.tls.passphrase.*.source` | enum: env \| file \| exec \| store | null |
| `models.providers.*.request.tls.passphrase.*.id` | string | null |
| `models.providers.*.request.tls.passphrase.*.provider` | string | null |
| `models.providers.*.request.tls.serverName` | string \| null | null |
| `models.providers.*.timeoutSeconds` | integer \| null | null |
| `models.usage` | object \| null | null |
| `models.usage.cacheTtlMs` | integer \| null | null |

## nodeHost

| Option | Type | Default |
| --- | --- | --- |
| `nodeHost` | object \| null | null |
| `nodeHost.agentRuns` | object \| null | null |
| `nodeHost.agentRuns.claude` | object \| null | null |
| `nodeHost.agentRuns.claude.enabled` | boolean \| null | null |
| `nodeHost.autoUpdate` | object \| null | null |
| `nodeHost.autoUpdate.enabled` | boolean \| null | null |
| `nodeHost.browserProxy` | object \| null | null |
| `nodeHost.browserProxy.allowProfiles` | list of string \| null | null |
| `nodeHost.browserProxy.enabled` | boolean \| null | null |
| `nodeHost.mcp` | object \| null | null |
| `nodeHost.mcp.servers` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `nodeHost.mcp.servers.*.args` | list of string \| null | null |
| `nodeHost.mcp.servers.*.auth` | enum: oauth \| null | null |
| `nodeHost.mcp.servers.*.clientCert` | string \| null | null |
| `nodeHost.mcp.servers.*.clientKey` | string \| null | null |
| `nodeHost.mcp.servers.*.codex` | object \| null | null |
| `nodeHost.mcp.servers.*.codex.agents` | list of string \| null | null |
| `nodeHost.mcp.servers.*.codex.defaultToolsApprovalMode` | enum: auto \| prompt \| approve \| null | null |
| `nodeHost.mcp.servers.*.command` | string \| null | null |
| `nodeHost.mcp.servers.*.connectionTimeoutMs` | number \| null | null |
| `nodeHost.mcp.servers.*.cwd` | string \| null | null |
| `nodeHost.mcp.servers.*.enabled` | boolean \| null | null |
| `nodeHost.mcp.servers.*.env` | map of string \| number \| boolean \| null | null |
| `nodeHost.mcp.servers.*.headers` | map of string \| number \| boolean \| null | null |
| `nodeHost.mcp.servers.*.oauth` | object \| null | null |
| `nodeHost.mcp.servers.*.oauth.authProfileId` | string \| null | null |
| `nodeHost.mcp.servers.*.oauth.clientMetadataUrl` | string \| null | null |
| `nodeHost.mcp.servers.*.oauth.identity` | enum: shared \| per-requester \| null | null |
| `nodeHost.mcp.servers.*.oauth.redirectUrl` | string \| null | null |
| `nodeHost.mcp.servers.*.oauth.scope` | string \| null | null |
| `nodeHost.mcp.servers.*.requestTimeoutMs` | number \| null | null |
| `nodeHost.mcp.servers.*.sslVerify` | boolean \| null | null |
| `nodeHost.mcp.servers.*.supportsParallelToolCalls` | boolean \| null | null |
| `nodeHost.mcp.servers.*.toolFilter` | object \| null | null |
| `nodeHost.mcp.servers.*.toolFilter.exclude` | list of string \| null | null |
| `nodeHost.mcp.servers.*.toolFilter.include` | list of string \| null | null |
| `nodeHost.mcp.servers.*.transport` | enum: stdio \| enum: sse \| enum: streamable-http \| null | null |
| `nodeHost.mcp.servers.*.url` | string \| null | null |
| `nodeHost.skills` | object \| null | null |
| `nodeHost.skills.enabled` | boolean \| null | null |
| `nodeHost.workerRuns` | object \| null | null |
| `nodeHost.workerRuns.capacity` | integer \| null | null |
| `nodeHost.workerRuns.containerImage` | string \| null | null |
| `nodeHost.workerRuns.enabled` | boolean \| null | null |
| `nodeHost.workerRuns.folders` | list of string \| null | null |
| `nodeHost.workerRuns.isolation` | enum: none \| container \| filesystem \| null | null |

## plugins

| Option | Type | Default |
| --- | --- | --- |
| `plugins` | object \| null | null |
| `plugins.allow` | list of string \| null | null |
| `plugins.deny` | list of string \| null | null |
| `plugins.enabled` | boolean \| null | null |
| `plugins.entries` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `plugins.entries.*.allowMetrics` | boolean \| null | null |
| `plugins.entries.*.config` | map of anything \| null | null |
| `plugins.entries.*.enabled` | boolean \| null | null |
| `plugins.entries.*.hooks` | object \| null | null |
| `plugins.entries.*.hooks.allowConversationAccess` | boolean \| null | null |
| `plugins.entries.*.hooks.allowModelRequest` | boolean \| null | null |
| `plugins.entries.*.hooks.allowPromptModification` | boolean \| null | null |
| `plugins.entries.*.hooks.timeoutMs` | integer \| null | null |
| `plugins.entries.*.hooks.timeouts` | map of integer \| null | null |
| `plugins.entries.*.llm` | object \| null | null |
| `plugins.entries.*.llm.allowAgentIdOverride` | boolean \| null | null |
| `plugins.entries.*.llm.allowAuthProfileOverride` | boolean \| null | null |
| `plugins.entries.*.llm.allowModelOverride` | boolean \| null | null |
| `plugins.entries.*.llm.allowedCompletionModels` | list of string \| null | null |
| `plugins.entries.*.llm.allowedModels` | list of string \| null | null |
| `plugins.entries.*.memoryBackend` | boolean \| null | null |
| `plugins.entries.*.subagent` | object \| null | null |
| `plugins.entries.*.subagent.allowModelOverride` | boolean \| null | null |
| `plugins.entries.*.subagent.allowedModels` | list of string \| null | null |
| `plugins.load` | object \| null | null |
| `plugins.load.paths` | list of string \| null | null |
| `plugins.slots` | object \| null | null |
| `plugins.slots.contextEngine` | string \| null | null |
| `plugins.slots.memory` | string \| null | null |

## proxy

| Option | Type | Default |
| --- | --- | --- |
| `proxy` | object \| null | null |
| `proxy.enabled` | boolean \| null | null |
| `proxy.loopbackMode` | enum: gateway-only \| proxy \| block \| null | null |
| `proxy.proxyUrl` | string \| null | null |
| `proxy.tls` | object \| null | null |
| `proxy.tls.caFile` | string \| null | null |

## repositoryBranchPrefix

| Option | Type | Default |
| --- | --- | --- |
| `repositoryBranchPrefix` | string \| null | null |

## secrets

| Option | Type | Default |
| --- | --- | --- |
| `secrets` | object \| null | null |
| `secrets.defaults` | object \| null | null |
| `secrets.defaults.env` | string \| null | null |
| `secrets.defaults.exec` | string \| null | null |
| `secrets.defaults.file` | string \| null | null |
| `secrets.defaults.store` | string \| null | null |
| `secrets.egressProxy` | object \| null | null |
| `secrets.egressProxy.allowedHosts` | list of string \| null | null |
| `secrets.egressProxy.bypassHosts` | list of string \| null | null |
| `secrets.egressProxy.enabled` | boolean \| null | null |
| `secrets.providers` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `secrets.providers.*.source` | enum: env \| file \| exec \| store | null |
| `secrets.providers.*.allowlist` | list of string \| null | null |
| `secrets.providers.*.args` | list of string \| null | null |
| `secrets.providers.*.command` | string \| null | null |
| `secrets.providers.*.env` | map of string \| null | null |
| `secrets.providers.*.jsonOnly` | boolean \| null | null |
| `secrets.providers.*.maxBytes` | integer \| null | null |
| `secrets.providers.*.maxOutputBytes` | integer \| null | null |
| `secrets.providers.*.mode` | enum: singleValue \| enum: json \| null | null |
| `secrets.providers.*.noOutputTimeoutMs` | integer \| null | null |
| `secrets.providers.*.passEnv` | list of string \| null | null |
| `secrets.providers.*.path` | string \| null | null |
| `secrets.providers.*.pluginIntegration` | object \| null | null |
| `secrets.providers.*.pluginIntegration.integrationId` | string | null |
| `secrets.providers.*.pluginIntegration.pluginId` | string | null |
| `secrets.providers.*.timeoutMs` | integer \| null | null |
| `secrets.providers.*.trustedDirs` | list of string \| null | null |

## security

| Option | Type | Default |
| --- | --- | --- |
| `security` | object \| null | null |
| `security.audit` | object \| null | null |
| `security.audit.suppressions` | list of object \| null (dynamic keys) | null |
| `security.audit.suppressions.*.checkId` | string | null |
| `security.audit.suppressions.*.detailIncludes` | string \| null | null |
| `security.audit.suppressions.*.reason` | string \| null | null |
| `security.audit.suppressions.*.titleIncludes` | string \| null | null |
| `security.installPolicy` | object \| null | null |
| `security.installPolicy.enabled` | boolean \| null | null |
| `security.installPolicy.exec` | object \| null | null |
| `security.installPolicy.exec.args` | list of string \| null | null |
| `security.installPolicy.exec.command` | string | null |
| `security.installPolicy.exec.env` | map of string \| null | null |
| `security.installPolicy.exec.maxOutputBytes` | integer \| null | null |
| `security.installPolicy.exec.noOutputTimeoutMs` | integer \| null | null |
| `security.installPolicy.exec.passEnv` | list of string \| null | null |
| `security.installPolicy.exec.source` | enum: exec | null |
| `security.installPolicy.exec.timeoutMs` | integer \| null | null |
| `security.installPolicy.exec.trustedDirs` | list of string \| null | null |
| `security.installPolicy.targets` | list of enum: skill \| enum: plugin \| null | null |

## session

| Option | Type | Default |
| --- | --- | --- |
| `session` | object \| null | null |
| `session.communication` | object \| null | null |
| `session.communication.receive` | enum: always \| ask \| never \| null | null |
| `session.communication.send` | enum: always \| ask \| never \| null | null |
| `session.dmScope` | enum: main \| per-peer \| per-channel-peer \| per-account-channel-peer \| null | null |
| `session.groupScope` | enum: main \| per-group \| null | null |
| `session.identityLinks` | map of list of string \| null | null |
| `session.mainKey` | string \| null | null |
| `session.maintenance` | object \| null | null |
| `session.maintenance.archiveDashboardAfter` | string \| number \| t.enum [ false ] \| t.enum [ 0 ] \| null | null |
| `session.maintenance.coldStorage` | object \| null | null |
| `session.maintenance.coldStorage.afterDays` | integer \| null | null |
| `session.maintenance.coldStorage.enabled` | boolean \| null | null |
| `session.maintenance.highWaterBytes` | string \| number \| null | null |
| `session.maintenance.maxDiskBytes` | string \| number \| t.enum [ false ] \| null | null |
| `session.maintenance.maxEntries` | integer \| null | null |
| `session.maintenance.mode` | enum: enforce \| warn \| null | null |
| `session.maintenance.preserveRecent` | string \| number \| t.enum [ false ] \| null | null |
| `session.maintenance.pruneAfter` | string \| number \| null | null |
| `session.maintenance.resetArchiveRetention` | string \| number \| t.enum [ false ] \| null | null |
| `session.notifyOnCreate` | boolean \| null | null |
| `session.reset` | object \| null | null |
| `session.reset.atHour` | integer \| null | null |
| `session.reset.idleMinutes` | integer \| null | null |
| `session.reset.mode` | enum: none \| enum: daily \| enum: idle \| null | null |
| `session.resetByChannel` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `session.resetByChannel.*.atHour` | integer \| null | null |
| `session.resetByChannel.*.idleMinutes` | integer \| null | null |
| `session.resetByChannel.*.mode` | enum: none \| enum: daily \| enum: idle \| null | null |
| `session.resetByType` | object \| null | null |
| `session.resetByType.direct` | object \| null | null |
| `session.resetByType.direct.atHour` | integer \| null | null |
| `session.resetByType.direct.idleMinutes` | integer \| null | null |
| `session.resetByType.direct.mode` | enum: none \| enum: daily \| enum: idle \| null | null |
| `session.resetByType.group` | object \| null | null |
| `session.resetByType.group.atHour` | integer \| null | null |
| `session.resetByType.group.idleMinutes` | integer \| null | null |
| `session.resetByType.group.mode` | enum: none \| enum: daily \| enum: idle \| null | null |
| `session.resetByType.thread` | object \| null | null |
| `session.resetByType.thread.atHour` | integer \| null | null |
| `session.resetByType.thread.idleMinutes` | integer \| null | null |
| `session.resetByType.thread.mode` | enum: none \| enum: daily \| enum: idle \| null | null |
| `session.resetTriggers` | list of string \| null | null |
| `session.scope` | enum: per-sender \| enum: global \| null | null |
| `session.sendPolicy` | object \| null | null |
| `session.sendPolicy.default` | enum: allow \| enum: deny \| null | null |
| `session.sendPolicy.rules` | list of object \| null (dynamic keys) | null |
| `session.sendPolicy.rules.*.action` | enum: allow \| enum: deny | null |
| `session.sendPolicy.rules.*.match` | object \| null | null |
| `session.sendPolicy.rules.*.match.channel` | string \| null | null |
| `session.sendPolicy.rules.*.match.chatType` | enum: direct \| enum: group \| enum: channel \| null | null |
| `session.sendPolicy.rules.*.match.keyPrefix` | string \| null | null |
| `session.sendPolicy.rules.*.match.rawKeyPrefix` | string \| null | null |
| `session.sharing` | object \| null | null |
| `session.sharing.drafts` | boolean \| null | null |
| `session.sharing.readOnly` | boolean \| null | null |
| `session.sharing.suggest` | boolean \| null | null |
| `session.store` | string \| null | null |
| `session.threadBindings` | object \| null | null |
| `session.threadBindings.defaultSpawnContext` | enum: isolated \| fork \| null | null |
| `session.threadBindings.enabled` | boolean \| null | null |
| `session.threadBindings.idleHours` | number \| null | null |
| `session.threadBindings.maxAgeHours` | number \| null | null |
| `session.threadBindings.spawnSessions` | boolean \| null | null |

## skills

| Option | Type | Default |
| --- | --- | --- |
| `skills` | object \| null | null |
| `skills.allowBundled` | list of string \| null | null |
| `skills.entries` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `skills.entries.*.apiKey` | string \| object \| null (dynamic keys) | null |
| `skills.entries.*.apiKey.*.source` | enum: env \| file \| exec \| store | null |
| `skills.entries.*.apiKey.*.id` | string | null |
| `skills.entries.*.apiKey.*.provider` | string | null |
| `skills.entries.*.config` | map of anything \| null | null |
| `skills.entries.*.enabled` | boolean \| null | null |
| `skills.entries.*.env` | map of string \| null | null |
| `skills.install` | object \| null | null |
| `skills.install.allowUploadedArchives` | boolean \| null | null |
| `skills.install.nodeManager` | enum: npm \| enum: pnpm \| enum: yarn \| enum: bun \| null | null |
| `skills.install.preferBrew` | boolean \| null | null |
| `skills.limits` | object \| null | null |
| `skills.limits.maxCandidatesPerRoot` | integer \| null | null |
| `skills.limits.maxSkillFileBytes` | integer \| null | null |
| `skills.limits.maxSkillsInPrompt` | integer \| null | null |
| `skills.limits.maxSkillsLoadedPerSource` | integer \| null | null |
| `skills.limits.maxSkillsPromptChars` | integer \| null | null |
| `skills.load` | object \| null | null |
| `skills.load.allowSymlinkTargets` | list of string \| null | null |
| `skills.load.extraDirs` | list of string \| null | null |
| `skills.load.watch` | boolean \| null | null |

## storage

| Option | Type | Default |
| --- | --- | --- |
| `storage` | object \| null | null |
| `storage.locations` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `storage.locations.*.encryption` | enum: none \| object (dynamic keys) | null |
| `storage.locations.*.encryption.*.passphrase` | string \| object (dynamic keys) | null |
| `storage.locations.*.encryption.*.passphrase.*.source` | enum: env \| file \| exec \| store | null |
| `storage.locations.*.encryption.*.passphrase.*.id` | string | null |
| `storage.locations.*.encryption.*.passphrase.*.provider` | string | null |
| `storage.locations.*.provider` | string | null |
| `storage.locations.*.settings` | map of anything | null |

## surfaces

| Option | Type | Default |
| --- | --- | --- |
| `surfaces` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `surfaces.*.silentReply` | object \| null | null |
| `surfaces.*.silentReply.group` | enum: allow \| enum: disallow \| null | null |

## talk

| Option | Type | Default |
| --- | --- | --- |
| `talk` | object \| null | null |
| `talk.agentId` | string \| null | null |
| `talk.consultFastMode` | boolean \| null | null |
| `talk.consultThinkingLevel` | enum: off \| minimal \| low \| medium \| high \| xhigh \| adaptive \| max \| ultra \| null | null |
| `talk.interruptOnSpeech` | boolean \| null | null |
| `talk.provider` | string \| null | null |
| `talk.providers` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `talk.providers.*.apiKey` | string \| object \| null (dynamic keys) | null |
| `talk.providers.*.apiKey.*.source` | enum: env \| file \| exec \| store | null |
| `talk.providers.*.apiKey.*.id` | string | null |
| `talk.providers.*.apiKey.*.provider` | string | null |
| `talk.realtime` | object \| null | null |
| `talk.realtime.brain` | enum: agent-consult \| direct-tools \| none \| null | null |
| `talk.realtime.consultRouting` | enum: provider-direct \| force-agent-consult \| null | null |
| `talk.realtime.instructions` | string \| null | null |
| `talk.realtime.mode` | enum: realtime \| stt-tts \| transcription \| null | null |
| `talk.realtime.model` | string \| null | null |
| `talk.realtime.prefixPaddingMs` | integer \| null | null |
| `talk.realtime.provider` | string \| null | null |
| `talk.realtime.providers` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `talk.realtime.providers.*.apiKey` | string \| object \| null (dynamic keys) | null |
| `talk.realtime.providers.*.apiKey.*.source` | enum: env \| file \| exec \| store | null |
| `talk.realtime.providers.*.apiKey.*.id` | string | null |
| `talk.realtime.providers.*.apiKey.*.provider` | string | null |
| `talk.realtime.providers.*.inputTranscriptionModel` | string \| null | null |
| `talk.realtime.reasoningEffort` | string \| null | null |
| `talk.realtime.silenceDurationMs` | integer \| null | null |
| `talk.realtime.speakerVoice` | string \| null | null |
| `talk.realtime.speakerVoiceId` | string \| null | null |
| `talk.realtime.transport` | enum: webrtc \| provider-websocket \| gateway-relay \| managed-room \| null | null |
| `talk.realtime.vadThreshold` | number \| null | null |
| `talk.silenceTimeoutMs` | integer \| null | null |
| `talk.speechLocale` | string \| null | null |
| `talk.transcription` | object \| null | null |
| `talk.transcription.provider` | string \| null | null |

## telemetry

| Option | Type | Default |
| --- | --- | --- |
| `telemetry` | object \| null | null |
| `telemetry.consentedAt` | string \| null | null |
| `telemetry.enabled` | boolean \| null | null |

## tools

| Option | Type | Default |
| --- | --- | --- |
| `tools` | object \| null | null |
| `tools.agentToAgent` | object \| null | null |
| `tools.agentToAgent.allow` | list of string \| null | null |
| `tools.agentToAgent.enabled` | boolean \| null | null |
| `tools.allow` | list of string \| null | null |
| `tools.alsoAllow` | list of string \| null | null |
| `tools.byProvider` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `tools.byProvider.*.allow` | list of string \| null | null |
| `tools.byProvider.*.alsoAllow` | list of string \| null | null |
| `tools.byProvider.*.deny` | list of string \| null | null |
| `tools.byProvider.*.exec` | object \| null | null |
| `tools.byProvider.*.exec.mode` | enum: deny \| allowlist \| ask \| auto \| full \| null | null |
| `tools.byProvider.*.profile` | enum: minimal \| enum: coding \| enum: messaging \| enum: full \| null | null |
| `tools.codeMode` | boolean \| enum: auto \| object \| null (dynamic keys) | null |
| `tools.codeMode.*.enabled` | boolean \| enum: auto \| null | null |
| `tools.codeMode.*.executor` | enum: node \| quickjs \| null | null |
| `tools.codeMode.*.maxOutputBytes` | integer \| null | null |
| `tools.codeMode.*.maxPendingToolCalls` | integer \| null | null |
| `tools.codeMode.*.maxSearchLimit` | integer \| null | null |
| `tools.codeMode.*.maxSnapshotBytes` | integer \| null | null |
| `tools.codeMode.*.memoryLimitBytes` | integer \| null | null |
| `tools.codeMode.*.mode` | enum: only \| null | null |
| `tools.codeMode.*.searchDefaultLimit` | integer \| null | null |
| `tools.codeMode.*.snapshotTtlSeconds` | integer \| null | null |
| `tools.codeMode.*.timeoutMs` | integer \| null | null |
| `tools.deny` | list of string \| null | null |
| `tools.elevated` | object \| null | null |
| `tools.elevated.allowFrom` | map of list of string \| number \| null | null |
| `tools.elevated.enabled` | boolean \| null | null |
| `tools.exec` | object \| null | null |
| `tools.exec.applyPatch` | object \| null | null |
| `tools.exec.applyPatch.allowModels` | list of string \| null | null |
| `tools.exec.applyPatch.enabled` | boolean \| null | null |
| `tools.exec.applyPatch.workspaceOnly` | boolean \| null | null |
| `tools.exec.approvalRunningNoticeMs` | integer \| null | null |
| `tools.exec.ask` | enum: off \| on-miss \| always \| null | null |
| `tools.exec.backgroundMs` | integer \| null | null |
| `tools.exec.cleanupMs` | integer \| null | null |
| `tools.exec.commandHighlighting` | boolean \| null | null |
| `tools.exec.grantExpiryDays` | integer \| null | null |
| `tools.exec.host` | enum: auto \| sandbox \| gateway \| node \| null | null |
| `tools.exec.mode` | enum: deny \| allowlist \| ask \| auto \| full \| null | null |
| `tools.exec.node` | string \| null | null |
| `tools.exec.notifyOnExit` | boolean \| null | null |
| `tools.exec.notifyOnExitEmptySuccess` | boolean \| null | null |
| `tools.exec.pathPrepend` | list of string \| null | null |
| `tools.exec.reviewer` | object \| null | null |
| `tools.exec.reviewer.fastMode` | boolean \| null | null |
| `tools.exec.reviewer.model` | string \| object \| null (dynamic keys) | null |
| `tools.exec.reviewer.model.*.fallbacks` | list of string \| null | null |
| `tools.exec.reviewer.model.*.primary` | string \| null | null |
| `tools.exec.reviewer.thinking` | enum: minimal \| low \| medium \| high \| xhigh \| max \| null | null |
| `tools.exec.reviewer.timeoutMs` | integer \| null | null |
| `tools.exec.safeBinProfiles` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `tools.exec.safeBinProfiles.*.allowedValueFlags` | list of string \| null | null |
| `tools.exec.safeBinProfiles.*.deniedFlags` | list of string \| null | null |
| `tools.exec.safeBinProfiles.*.maxPositional` | integer \| null | null |
| `tools.exec.safeBinProfiles.*.minPositional` | integer \| null | null |
| `tools.exec.safeBinTrustedDirs` | list of string \| null | null |
| `tools.exec.safeBins` | list of string \| null | null |
| `tools.exec.security` | enum: deny \| allowlist \| full \| null | null |
| `tools.exec.strictInlineEval` | boolean \| null | null |
| `tools.exec.timeoutSeconds` | integer \| null | null |
| `tools.fs` | object \| null | null |
| `tools.fs.workspaceOnly` | boolean \| null | null |
| `tools.gatewayPolicy` | object \| null | null |
| `tools.gatewayPolicy.actions` | map of list of string \| null | null |
| `tools.gatewayPolicy.allow` | list of string | null |
| `tools.gatewayPolicy.automations` | object \| null | null |
| `tools.gatewayPolicy.automations.allowCommandJobs` | boolean \| null | null |
| `tools.gatewayPolicy.automations.scope` | enum: caller \| null | null |
| `tools.github` | object \| object \| null (dynamic keys) | null |
| `tools.github.*.gitAuthor` | object \| null | null |
| `tools.github.*.gitAuthor.email` | string \| null | null |
| `tools.github.*.gitAuthor.name` | string \| null | null |
| `tools.github.*.kind` | enum: oauth \| null | null |
| `tools.github.*.profileId` | string | null |
| `tools.links` | object \| null | null |
| `tools.links.enabled` | boolean \| null | null |
| `tools.links.maxLinks` | integer \| null | null |
| `tools.links.models` | list of object \| null (dynamic keys) | null |
| `tools.links.models.*.args` | list of string \| null | null |
| `tools.links.models.*.command` | string | null |
| `tools.links.models.*.timeoutSeconds` | integer \| null | null |
| `tools.links.models.*.type` | enum: cli \| null | null |
| `tools.links.scope` | object \| null | null |
| `tools.links.scope.default` | enum: allow \| enum: deny \| null | null |
| `tools.links.scope.rules` | list of object \| null (dynamic keys) | null |
| `tools.links.scope.rules.*.action` | enum: allow \| enum: deny | null |
| `tools.links.scope.rules.*.match` | object \| null | null |
| `tools.links.scope.rules.*.match.channel` | string \| null | null |
| `tools.links.scope.rules.*.match.chatType` | enum: direct \| enum: group \| enum: channel \| null | null |
| `tools.links.scope.rules.*.match.keyPrefix` | string \| null | null |
| `tools.links.scope.rules.*.match.rawKeyPrefix` | string \| null | null |
| `tools.links.timeoutSeconds` | integer \| null | null |
| `tools.loopDetection` | object \| null | null |
| `tools.loopDetection.enabled` | boolean \| null | null |
| `tools.media` | object \| null | null |
| `tools.media.audio` | object \| null | null |
| `tools.media.audio.attachments` | object \| null | null |
| `tools.media.audio.attachments.maxAttachments` | integer \| null | null |
| `tools.media.audio.attachments.mode` | enum: first \| enum: all \| null | null |
| `tools.media.audio.attachments.prefer` | enum: first \| enum: last \| enum: path \| enum: url \| null | null |
| `tools.media.audio.baseUrl` | string \| null | null |
| `tools.media.audio.echoFormat` | string \| null | null |
| `tools.media.audio.echoTranscript` | boolean \| null | null |
| `tools.media.audio.enabled` | boolean \| null | null |
| `tools.media.audio.headers` | map of string \| null | null |
| `tools.media.audio.language` | string \| null | null |
| `tools.media.audio.maxBytes` | integer \| null | null |
| `tools.media.audio.maxChars` | integer \| null | null |
| `tools.media.audio.preferredModel` | string \| null | null |
| `tools.media.audio.prompt` | string \| null | null |
| `tools.media.audio.providerOptions` | map of map of string \| number \| boolean \| list of string \| null | null |
| `tools.media.audio.request` | object \| null | null |
| `tools.media.audio.request.auth` | object \| object \| object \| null (dynamic keys) | null |
| `tools.media.audio.request.auth.*.mode` | enum: provider-default | null |
| `tools.media.audio.request.headers` | map of string \| object \| null (dynamic keys) | null |
| `tools.media.audio.request.headers.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.audio.request.headers.*.id` | string | null |
| `tools.media.audio.request.headers.*.provider` | string | null |
| `tools.media.audio.request.proxy` | object \| object \| null (dynamic keys) | null |
| `tools.media.audio.request.proxy.*.mode` | enum: env-proxy | null |
| `tools.media.audio.request.proxy.*.tls` | object \| null | null |
| `tools.media.audio.request.proxy.*.tls.ca` | string \| object \| null (dynamic keys) | null |
| `tools.media.audio.request.proxy.*.tls.ca.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.audio.request.proxy.*.tls.ca.*.id` | string | null |
| `tools.media.audio.request.proxy.*.tls.ca.*.provider` | string | null |
| `tools.media.audio.request.proxy.*.tls.cert` | string \| object \| null (dynamic keys) | null |
| `tools.media.audio.request.proxy.*.tls.cert.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.audio.request.proxy.*.tls.cert.*.id` | string | null |
| `tools.media.audio.request.proxy.*.tls.cert.*.provider` | string | null |
| `tools.media.audio.request.proxy.*.tls.insecureSkipVerify` | boolean \| null | null |
| `tools.media.audio.request.proxy.*.tls.key` | string \| object \| null (dynamic keys) | null |
| `tools.media.audio.request.proxy.*.tls.key.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.audio.request.proxy.*.tls.key.*.id` | string | null |
| `tools.media.audio.request.proxy.*.tls.key.*.provider` | string | null |
| `tools.media.audio.request.proxy.*.tls.passphrase` | string \| object \| null (dynamic keys) | null |
| `tools.media.audio.request.proxy.*.tls.passphrase.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.audio.request.proxy.*.tls.passphrase.*.id` | string | null |
| `tools.media.audio.request.proxy.*.tls.passphrase.*.provider` | string | null |
| `tools.media.audio.request.proxy.*.tls.serverName` | string \| null | null |
| `tools.media.audio.request.tls` | object \| null | null |
| `tools.media.audio.request.tls.ca` | string \| object \| null (dynamic keys) | null |
| `tools.media.audio.request.tls.ca.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.audio.request.tls.ca.*.id` | string | null |
| `tools.media.audio.request.tls.ca.*.provider` | string | null |
| `tools.media.audio.request.tls.cert` | string \| object \| null (dynamic keys) | null |
| `tools.media.audio.request.tls.cert.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.audio.request.tls.cert.*.id` | string | null |
| `tools.media.audio.request.tls.cert.*.provider` | string | null |
| `tools.media.audio.request.tls.insecureSkipVerify` | boolean \| null | null |
| `tools.media.audio.request.tls.key` | string \| object \| null (dynamic keys) | null |
| `tools.media.audio.request.tls.key.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.audio.request.tls.key.*.id` | string | null |
| `tools.media.audio.request.tls.key.*.provider` | string | null |
| `tools.media.audio.request.tls.passphrase` | string \| object \| null (dynamic keys) | null |
| `tools.media.audio.request.tls.passphrase.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.audio.request.tls.passphrase.*.id` | string | null |
| `tools.media.audio.request.tls.passphrase.*.provider` | string | null |
| `tools.media.audio.request.tls.serverName` | string \| null | null |
| `tools.media.audio.scope` | object \| null | null |
| `tools.media.audio.scope.default` | enum: allow \| enum: deny \| null | null |
| `tools.media.audio.scope.rules` | list of object \| null (dynamic keys) | null |
| `tools.media.audio.scope.rules.*.action` | enum: allow \| enum: deny | null |
| `tools.media.audio.scope.rules.*.match` | object \| null | null |
| `tools.media.audio.scope.rules.*.match.channel` | string \| null | null |
| `tools.media.audio.scope.rules.*.match.chatType` | enum: direct \| enum: group \| enum: channel \| null | null |
| `tools.media.audio.scope.rules.*.match.keyPrefix` | string \| null | null |
| `tools.media.audio.scope.rules.*.match.rawKeyPrefix` | string \| null | null |
| `tools.media.audio.timeoutSeconds` | integer \| null | null |
| `tools.media.concurrency` | integer \| null | null |
| `tools.media.image` | object \| null | null |
| `tools.media.image.attachments` | object \| null | null |
| `tools.media.image.attachments.maxAttachments` | integer \| null | null |
| `tools.media.image.attachments.mode` | enum: first \| enum: all \| null | null |
| `tools.media.image.attachments.prefer` | enum: first \| enum: last \| enum: path \| enum: url \| null | null |
| `tools.media.image.baseUrl` | string \| null | null |
| `tools.media.image.enabled` | boolean \| null | null |
| `tools.media.image.headers` | map of string \| null | null |
| `tools.media.image.language` | string \| null | null |
| `tools.media.image.maxBytes` | integer \| null | null |
| `tools.media.image.maxChars` | integer \| null | null |
| `tools.media.image.preferredModel` | string \| null | null |
| `tools.media.image.prompt` | string \| null | null |
| `tools.media.image.providerOptions` | map of map of string \| number \| boolean \| list of string \| null | null |
| `tools.media.image.request` | object \| null | null |
| `tools.media.image.request.auth` | object \| object \| object \| null (dynamic keys) | null |
| `tools.media.image.request.auth.*.mode` | enum: provider-default | null |
| `tools.media.image.request.headers` | map of string \| object \| null (dynamic keys) | null |
| `tools.media.image.request.headers.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.image.request.headers.*.id` | string | null |
| `tools.media.image.request.headers.*.provider` | string | null |
| `tools.media.image.request.proxy` | object \| object \| null (dynamic keys) | null |
| `tools.media.image.request.proxy.*.mode` | enum: env-proxy | null |
| `tools.media.image.request.proxy.*.tls` | object \| null | null |
| `tools.media.image.request.proxy.*.tls.ca` | string \| object \| null (dynamic keys) | null |
| `tools.media.image.request.proxy.*.tls.ca.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.image.request.proxy.*.tls.ca.*.id` | string | null |
| `tools.media.image.request.proxy.*.tls.ca.*.provider` | string | null |
| `tools.media.image.request.proxy.*.tls.cert` | string \| object \| null (dynamic keys) | null |
| `tools.media.image.request.proxy.*.tls.cert.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.image.request.proxy.*.tls.cert.*.id` | string | null |
| `tools.media.image.request.proxy.*.tls.cert.*.provider` | string | null |
| `tools.media.image.request.proxy.*.tls.insecureSkipVerify` | boolean \| null | null |
| `tools.media.image.request.proxy.*.tls.key` | string \| object \| null (dynamic keys) | null |
| `tools.media.image.request.proxy.*.tls.key.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.image.request.proxy.*.tls.key.*.id` | string | null |
| `tools.media.image.request.proxy.*.tls.key.*.provider` | string | null |
| `tools.media.image.request.proxy.*.tls.passphrase` | string \| object \| null (dynamic keys) | null |
| `tools.media.image.request.proxy.*.tls.passphrase.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.image.request.proxy.*.tls.passphrase.*.id` | string | null |
| `tools.media.image.request.proxy.*.tls.passphrase.*.provider` | string | null |
| `tools.media.image.request.proxy.*.tls.serverName` | string \| null | null |
| `tools.media.image.request.tls` | object \| null | null |
| `tools.media.image.request.tls.ca` | string \| object \| null (dynamic keys) | null |
| `tools.media.image.request.tls.ca.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.image.request.tls.ca.*.id` | string | null |
| `tools.media.image.request.tls.ca.*.provider` | string | null |
| `tools.media.image.request.tls.cert` | string \| object \| null (dynamic keys) | null |
| `tools.media.image.request.tls.cert.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.image.request.tls.cert.*.id` | string | null |
| `tools.media.image.request.tls.cert.*.provider` | string | null |
| `tools.media.image.request.tls.insecureSkipVerify` | boolean \| null | null |
| `tools.media.image.request.tls.key` | string \| object \| null (dynamic keys) | null |
| `tools.media.image.request.tls.key.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.image.request.tls.key.*.id` | string | null |
| `tools.media.image.request.tls.key.*.provider` | string | null |
| `tools.media.image.request.tls.passphrase` | string \| object \| null (dynamic keys) | null |
| `tools.media.image.request.tls.passphrase.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.image.request.tls.passphrase.*.id` | string | null |
| `tools.media.image.request.tls.passphrase.*.provider` | string | null |
| `tools.media.image.request.tls.serverName` | string \| null | null |
| `tools.media.image.scope` | object \| null | null |
| `tools.media.image.scope.default` | enum: allow \| enum: deny \| null | null |
| `tools.media.image.scope.rules` | list of object \| null (dynamic keys) | null |
| `tools.media.image.scope.rules.*.action` | enum: allow \| enum: deny | null |
| `tools.media.image.scope.rules.*.match` | object \| null | null |
| `tools.media.image.scope.rules.*.match.channel` | string \| null | null |
| `tools.media.image.scope.rules.*.match.chatType` | enum: direct \| enum: group \| enum: channel \| null | null |
| `tools.media.image.scope.rules.*.match.keyPrefix` | string \| null | null |
| `tools.media.image.scope.rules.*.match.rawKeyPrefix` | string \| null | null |
| `tools.media.image.timeoutSeconds` | integer \| null | null |
| `tools.media.models` | list of object \| null (dynamic keys) | null |
| `tools.media.models.*.args` | list of string \| null | null |
| `tools.media.models.*.baseUrl` | string \| null | null |
| `tools.media.models.*.capabilities` | list of enum: image \| enum: audio \| enum: video \| null | null |
| `tools.media.models.*.command` | string \| null | null |
| `tools.media.models.*.headers` | map of string \| null | null |
| `tools.media.models.*.language` | string \| null | null |
| `tools.media.models.*.maxBytes` | integer \| null | null |
| `tools.media.models.*.maxChars` | integer \| null | null |
| `tools.media.models.*.model` | string \| null | null |
| `tools.media.models.*.preferredProfile` | string \| null | null |
| `tools.media.models.*.profile` | string \| null | null |
| `tools.media.models.*.prompt` | string \| null | null |
| `tools.media.models.*.provider` | string \| null | null |
| `tools.media.models.*.providerOptions` | map of map of string \| number \| boolean \| list of string \| null | null |
| `tools.media.models.*.request` | object \| null | null |
| `tools.media.models.*.request.auth` | object \| object \| object \| null (dynamic keys) | null |
| `tools.media.models.*.request.auth.*.mode` | enum: provider-default | null |
| `tools.media.models.*.request.headers` | map of string \| object \| null (dynamic keys) | null |
| `tools.media.models.*.request.headers.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.models.*.request.headers.*.id` | string | null |
| `tools.media.models.*.request.headers.*.provider` | string | null |
| `tools.media.models.*.request.proxy` | object \| object \| null (dynamic keys) | null |
| `tools.media.models.*.request.proxy.*.mode` | enum: env-proxy | null |
| `tools.media.models.*.request.proxy.*.tls` | object \| null | null |
| `tools.media.models.*.request.proxy.*.tls.ca` | string \| object \| null (dynamic keys) | null |
| `tools.media.models.*.request.proxy.*.tls.ca.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.models.*.request.proxy.*.tls.ca.*.id` | string | null |
| `tools.media.models.*.request.proxy.*.tls.ca.*.provider` | string | null |
| `tools.media.models.*.request.proxy.*.tls.cert` | string \| object \| null (dynamic keys) | null |
| `tools.media.models.*.request.proxy.*.tls.cert.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.models.*.request.proxy.*.tls.cert.*.id` | string | null |
| `tools.media.models.*.request.proxy.*.tls.cert.*.provider` | string | null |
| `tools.media.models.*.request.proxy.*.tls.insecureSkipVerify` | boolean \| null | null |
| `tools.media.models.*.request.proxy.*.tls.key` | string \| object \| null (dynamic keys) | null |
| `tools.media.models.*.request.proxy.*.tls.key.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.models.*.request.proxy.*.tls.key.*.id` | string | null |
| `tools.media.models.*.request.proxy.*.tls.key.*.provider` | string | null |
| `tools.media.models.*.request.proxy.*.tls.passphrase` | string \| object \| null (dynamic keys) | null |
| `tools.media.models.*.request.proxy.*.tls.passphrase.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.models.*.request.proxy.*.tls.passphrase.*.id` | string | null |
| `tools.media.models.*.request.proxy.*.tls.passphrase.*.provider` | string | null |
| `tools.media.models.*.request.proxy.*.tls.serverName` | string \| null | null |
| `tools.media.models.*.request.tls` | object \| null | null |
| `tools.media.models.*.request.tls.ca` | string \| object \| null (dynamic keys) | null |
| `tools.media.models.*.request.tls.ca.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.models.*.request.tls.ca.*.id` | string | null |
| `tools.media.models.*.request.tls.ca.*.provider` | string | null |
| `tools.media.models.*.request.tls.cert` | string \| object \| null (dynamic keys) | null |
| `tools.media.models.*.request.tls.cert.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.models.*.request.tls.cert.*.id` | string | null |
| `tools.media.models.*.request.tls.cert.*.provider` | string | null |
| `tools.media.models.*.request.tls.insecureSkipVerify` | boolean \| null | null |
| `tools.media.models.*.request.tls.key` | string \| object \| null (dynamic keys) | null |
| `tools.media.models.*.request.tls.key.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.models.*.request.tls.key.*.id` | string | null |
| `tools.media.models.*.request.tls.key.*.provider` | string | null |
| `tools.media.models.*.request.tls.passphrase` | string \| object \| null (dynamic keys) | null |
| `tools.media.models.*.request.tls.passphrase.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.models.*.request.tls.passphrase.*.id` | string | null |
| `tools.media.models.*.request.tls.passphrase.*.provider` | string | null |
| `tools.media.models.*.request.tls.serverName` | string \| null | null |
| `tools.media.models.*.timeoutSeconds` | integer \| null | null |
| `tools.media.models.*.type` | enum: provider \| enum: cli \| null | null |
| `tools.media.video` | object \| null | null |
| `tools.media.video.attachments` | object \| null | null |
| `tools.media.video.attachments.maxAttachments` | integer \| null | null |
| `tools.media.video.attachments.mode` | enum: first \| enum: all \| null | null |
| `tools.media.video.attachments.prefer` | enum: first \| enum: last \| enum: path \| enum: url \| null | null |
| `tools.media.video.baseUrl` | string \| null | null |
| `tools.media.video.enabled` | boolean \| null | null |
| `tools.media.video.headers` | map of string \| null | null |
| `tools.media.video.language` | string \| null | null |
| `tools.media.video.maxBytes` | integer \| null | null |
| `tools.media.video.maxChars` | integer \| null | null |
| `tools.media.video.preferredModel` | string \| null | null |
| `tools.media.video.prompt` | string \| null | null |
| `tools.media.video.providerOptions` | map of map of string \| number \| boolean \| list of string \| null | null |
| `tools.media.video.request` | object \| null | null |
| `tools.media.video.request.auth` | object \| object \| object \| null (dynamic keys) | null |
| `tools.media.video.request.auth.*.mode` | enum: provider-default | null |
| `tools.media.video.request.headers` | map of string \| object \| null (dynamic keys) | null |
| `tools.media.video.request.headers.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.video.request.headers.*.id` | string | null |
| `tools.media.video.request.headers.*.provider` | string | null |
| `tools.media.video.request.proxy` | object \| object \| null (dynamic keys) | null |
| `tools.media.video.request.proxy.*.mode` | enum: env-proxy | null |
| `tools.media.video.request.proxy.*.tls` | object \| null | null |
| `tools.media.video.request.proxy.*.tls.ca` | string \| object \| null (dynamic keys) | null |
| `tools.media.video.request.proxy.*.tls.ca.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.video.request.proxy.*.tls.ca.*.id` | string | null |
| `tools.media.video.request.proxy.*.tls.ca.*.provider` | string | null |
| `tools.media.video.request.proxy.*.tls.cert` | string \| object \| null (dynamic keys) | null |
| `tools.media.video.request.proxy.*.tls.cert.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.video.request.proxy.*.tls.cert.*.id` | string | null |
| `tools.media.video.request.proxy.*.tls.cert.*.provider` | string | null |
| `tools.media.video.request.proxy.*.tls.insecureSkipVerify` | boolean \| null | null |
| `tools.media.video.request.proxy.*.tls.key` | string \| object \| null (dynamic keys) | null |
| `tools.media.video.request.proxy.*.tls.key.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.video.request.proxy.*.tls.key.*.id` | string | null |
| `tools.media.video.request.proxy.*.tls.key.*.provider` | string | null |
| `tools.media.video.request.proxy.*.tls.passphrase` | string \| object \| null (dynamic keys) | null |
| `tools.media.video.request.proxy.*.tls.passphrase.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.video.request.proxy.*.tls.passphrase.*.id` | string | null |
| `tools.media.video.request.proxy.*.tls.passphrase.*.provider` | string | null |
| `tools.media.video.request.proxy.*.tls.serverName` | string \| null | null |
| `tools.media.video.request.tls` | object \| null | null |
| `tools.media.video.request.tls.ca` | string \| object \| null (dynamic keys) | null |
| `tools.media.video.request.tls.ca.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.video.request.tls.ca.*.id` | string | null |
| `tools.media.video.request.tls.ca.*.provider` | string | null |
| `tools.media.video.request.tls.cert` | string \| object \| null (dynamic keys) | null |
| `tools.media.video.request.tls.cert.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.video.request.tls.cert.*.id` | string | null |
| `tools.media.video.request.tls.cert.*.provider` | string | null |
| `tools.media.video.request.tls.insecureSkipVerify` | boolean \| null | null |
| `tools.media.video.request.tls.key` | string \| object \| null (dynamic keys) | null |
| `tools.media.video.request.tls.key.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.video.request.tls.key.*.id` | string | null |
| `tools.media.video.request.tls.key.*.provider` | string | null |
| `tools.media.video.request.tls.passphrase` | string \| object \| null (dynamic keys) | null |
| `tools.media.video.request.tls.passphrase.*.source` | enum: env \| file \| exec \| store | null |
| `tools.media.video.request.tls.passphrase.*.id` | string | null |
| `tools.media.video.request.tls.passphrase.*.provider` | string | null |
| `tools.media.video.request.tls.serverName` | string \| null | null |
| `tools.media.video.scope` | object \| null | null |
| `tools.media.video.scope.default` | enum: allow \| enum: deny \| null | null |
| `tools.media.video.scope.rules` | list of object \| null (dynamic keys) | null |
| `tools.media.video.scope.rules.*.action` | enum: allow \| enum: deny | null |
| `tools.media.video.scope.rules.*.match` | object \| null | null |
| `tools.media.video.scope.rules.*.match.channel` | string \| null | null |
| `tools.media.video.scope.rules.*.match.chatType` | enum: direct \| enum: group \| enum: channel \| null | null |
| `tools.media.video.scope.rules.*.match.keyPrefix` | string \| null | null |
| `tools.media.video.scope.rules.*.match.rawKeyPrefix` | string \| null | null |
| `tools.media.video.timeoutSeconds` | integer \| null | null |
| `tools.message` | object \| null | null |
| `tools.message.actions` | object \| null | null |
| `tools.message.actions.allow` | list of string \| null | null |
| `tools.message.broadcast` | object \| null | null |
| `tools.message.broadcast.enabled` | boolean \| null | null |
| `tools.message.crossContext` | object \| null | null |
| `tools.message.crossContext.allowAcrossProviders` | boolean \| null | null |
| `tools.message.crossContext.allowWithinProvider` | boolean \| null | null |
| `tools.message.crossContext.marker` | object \| null | null |
| `tools.message.crossContext.marker.enabled` | boolean \| null | null |
| `tools.message.crossContext.marker.prefix` | string \| null | null |
| `tools.message.crossContext.marker.suffix` | string \| null | null |
| `tools.openclaw` | object \| null | null |
| `tools.openclaw.autoApproveChanges` | boolean \| null | null |
| `tools.profile` | enum: minimal \| enum: coding \| enum: messaging \| enum: full \| null | null |
| `tools.sandbox` | object \| null | null |
| `tools.sandbox.tools` | object \| null | null |
| `tools.sandbox.tools.allow` | list of string \| null | null |
| `tools.sandbox.tools.alsoAllow` | list of string \| null | null |
| `tools.sandbox.tools.deny` | list of string \| null | null |
| `tools.sessions` | object \| null | null |
| `tools.sessions.allowThreadTargets` | boolean \| null | null |
| `tools.sessions.visibility` | enum: self \| tree \| agent \| all \| null | null |
| `tools.sessions_spawn` | object \| null | null |
| `tools.sessions_spawn.attachments` | object \| null | null |
| `tools.sessions_spawn.attachments.enabled` | boolean \| null | null |
| `tools.sessions_spawn.attachments.maxFileBytes` | number \| null | null |
| `tools.sessions_spawn.attachments.maxFiles` | number \| null | null |
| `tools.sessions_spawn.attachments.maxTotalBytes` | number \| null | null |
| `tools.sessions_spawn.attachments.retainOnSessionKeep` | boolean \| null | null |
| `tools.subagents` | object \| null | null |
| `tools.subagents.tools` | object \| null | null |
| `tools.subagents.tools.allow` | list of string \| null | null |
| `tools.subagents.tools.alsoAllow` | list of string \| null | null |
| `tools.subagents.tools.deny` | list of string \| null | null |
| `tools.swarm` | boolean \| object \| null (dynamic keys) | null |
| `tools.swarm.*.defaultAgentId` | string \| null | null |
| `tools.swarm.*.enabled` | boolean \| null | null |
| `tools.swarm.*.maxChildrenPerGroup` | integer \| null | null |
| `tools.swarm.*.maxConcurrent` | integer \| null | null |
| `tools.swarm.*.maxTotalPerGroup` | integer \| null | null |
| `tools.swarm.*.waitTimeoutSecondsMax` | integer \| null | null |
| `tools.toolSearch` | boolean \| object \| null (dynamic keys) | null |
| `tools.toolSearch.*.enabled` | boolean \| null | null |
| `tools.toolSearch.*.exclude` | list of object \| null (dynamic keys) | null |
| `tools.toolSearch.*.exclude.*.name` | string \| null | null |
| `tools.toolSearch.*.exclude.*.source` | enum: openclaw \| mcp \| client \| null | null |
| `tools.toolSearch.*.include` | list of object \| null (dynamic keys) | null |
| `tools.toolSearch.*.include.*.name` | string \| null | null |
| `tools.toolSearch.*.include.*.source` | enum: openclaw \| mcp \| client \| null | null |
| `tools.toolSearch.*.maxSearchLimit` | integer \| null | null |
| `tools.toolSearch.*.mode` | enum: tools \| directory \| null | null |
| `tools.toolSearch.*.searchDefaultLimit` | integer \| null | null |
| `tools.toolsBySender` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `tools.toolsBySender.*.allow` | list of string \| null | null |
| `tools.toolsBySender.*.alsoAllow` | list of string \| null | null |
| `tools.toolsBySender.*.deny` | list of string \| null | null |
| `tools.updatePlan` | boolean \| null | null |
| `tools.web` | object \| null | null |
| `tools.web.fetch` | object \| null | null |
| `tools.web.fetch.cacheTtlMinutes` | number \| null | null |
| `tools.web.fetch.enabled` | boolean \| null | null |
| `tools.web.fetch.headers` | map of string \| null | null |
| `tools.web.fetch.maxChars` | integer \| null | null |
| `tools.web.fetch.maxCharsCap` | integer \| null | null |
| `tools.web.fetch.maxRedirects` | integer \| null | null |
| `tools.web.fetch.maxResponseBytes` | integer \| null | null |
| `tools.web.fetch.provider` | string \| null | null |
| `tools.web.fetch.readability` | boolean \| null | null |
| `tools.web.fetch.ssrfPolicy` | object \| null | null |
| `tools.web.fetch.ssrfPolicy.allowIpv6UniqueLocalRange` | boolean \| null | null |
| `tools.web.fetch.ssrfPolicy.allowRfc2544BenchmarkRange` | boolean \| null | null |
| `tools.web.fetch.ssrfPolicy.allowedHostnames` | list of string \| null | null |
| `tools.web.fetch.ssrfPolicy.blockedHostnames` | list of string \| null | null |
| `tools.web.fetch.ssrfPolicy.dangerouslyAllowPrivateNetwork` | boolean \| null | null |
| `tools.web.fetch.timeoutSeconds` | integer \| null | null |
| `tools.web.fetch.useTrustedEnvProxy` | boolean \| null | null |
| `tools.web.fetch.userAgent` | string \| null | null |
| `tools.web.search` | object \| null | null |
| `tools.web.search.cacheTtlMinutes` | number \| null | null |
| `tools.web.search.enabled` | boolean \| null | null |
| `tools.web.search.maxResults` | integer \| null | null |
| `tools.web.search.openaiCodex` | object \| null | null |
| `tools.web.search.openaiCodex.allowedDomains` | anything \| null | null |
| `tools.web.search.openaiCodex.contextSize` | enum: low \| enum: medium \| enum: high \| null | null |
| `tools.web.search.openaiCodex.enabled` | boolean \| null | null |
| `tools.web.search.openaiCodex.mode` | enum: cached \| enum: live \| null | null |
| `tools.web.search.openaiCodex.userLocation` | anything \| null | null |
| `tools.web.search.provider` | string \| null | null |
| `tools.web.search.timeoutSeconds` | integer \| null | null |

## transcripts

| Option | Type | Default |
| --- | --- | --- |
| `transcripts` | object \| null | null |
| `transcripts.autoStart` | list of object \| null (dynamic keys) | null |
| `transcripts.autoStart.*.accountId` | string \| null | null |
| `transcripts.autoStart.*.channelId` | string \| null | null |
| `transcripts.autoStart.*.guildId` | string \| null | null |
| `transcripts.autoStart.*.meetingUrl` | string \| null | null |
| `transcripts.autoStart.*.providerId` | string | null |
| `transcripts.autoStart.*.sessionId` | string \| null | null |
| `transcripts.autoStart.*.title` | string \| null | null |
| `transcripts.autoStart.*.whenOccupied` | boolean \| null | null |
| `transcripts.enabled` | boolean \| null | null |

## tts

| Option | Type | Default |
| --- | --- | --- |
| `tts` | object \| null | null |
| `tts.auto` | enum: off \| always \| inbound \| tagged \| null | null |
| `tts.enabled` | boolean \| null | null |
| `tts.maxTextLength` | integer \| null | null |
| `tts.mode` | enum: final \| all \| null | null |
| `tts.modelOverrides` | object \| null | null |
| `tts.modelOverrides.allowModelId` | boolean \| null | null |
| `tts.modelOverrides.allowNormalization` | boolean \| null | null |
| `tts.modelOverrides.allowProvider` | boolean \| null | null |
| `tts.modelOverrides.allowSeed` | boolean \| null | null |
| `tts.modelOverrides.allowText` | boolean \| null | null |
| `tts.modelOverrides.allowVoice` | boolean \| null | null |
| `tts.modelOverrides.allowVoiceSettings` | boolean \| null | null |
| `tts.modelOverrides.enabled` | boolean \| null | null |
| `tts.persona` | string \| null | null |
| `tts.personas` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `tts.personas.*.description` | string \| null | null |
| `tts.personas.*.fallbackPolicy` | enum: preserve-persona \| enum: provider-defaults \| enum: fail \| null | null |
| `tts.personas.*.label` | string \| null | null |
| `tts.personas.*.provider` | string \| null | null |
| `tts.personas.*.providers` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `tts.personas.*.providers.*.apiKey` | string \| object \| null (dynamic keys) | null |
| `tts.personas.*.providers.*.apiKey.*.source` | enum: env \| file \| exec \| store | null |
| `tts.personas.*.providers.*.apiKey.*.id` | string | null |
| `tts.personas.*.providers.*.apiKey.*.provider` | string | null |
| `tts.provider` | string \| null | null |
| `tts.providers` | map of object (dynamic keys) \| null (dynamic keys) | null |
| `tts.providers.*.apiKey` | string \| object \| null (dynamic keys) | null |
| `tts.providers.*.apiKey.*.source` | enum: env \| file \| exec \| store | null |
| `tts.providers.*.apiKey.*.id` | string | null |
| `tts.providers.*.apiKey.*.provider` | string | null |
| `tts.summaryModel` | string \| null | null |
| `tts.timeoutMs` | integer \| null | null |

## ui

| Option | Type | Default |
| --- | --- | --- |
| `ui` | object \| null | null |
| `ui.prefs` | object \| null | null |
| `ui.prefs.accent` | enum: theme \| anything \| null | null |
| `ui.prefs.chatFollowUpMode` | enum: steer \| enum: queue \| null | null |
| `ui.prefs.chatPersistCommentary` | boolean \| null | null |
| `ui.prefs.chatSendShortcut` | enum: enter \| enum: modifier-enter \| null | null |
| `ui.prefs.chatShowThinking` | boolean \| null | null |
| `ui.prefs.chatShowToolCalls` | boolean \| null | null |
| `ui.prefs.locale` | string \| null | null |
| `ui.prefs.sidebarEntries` | list of string \| null | null |
| `ui.prefs.theme` | enum: claw \| enum: knot \| enum: dash \| enum: absolutely \| enum: tide \| enum: beacon \| enum: phosphor \| enum: crt \| enum: manuscript \| enum: rose \| enum: miami \| enum: custom \| null | null |
| `ui.prefs.themeMode` | enum: light \| enum: dark \| enum: system \| null | null |
| `ui.seamColor` | string \| null | null |

## update

| Option | Type | Default |
| --- | --- | --- |
| `update` | object \| null | null |
| `update.auto` | object \| null | null |
| `update.auto.enabled` | boolean \| null | null |
| `update.auto.schedule` | string \| null | null |
| `update.channel` | enum: stable \| enum: extended-stable \| enum: beta \| enum: dev \| null | null |
| `update.checkOnStart` | boolean \| null | null |

## wizard

| Option | Type | Default |
| --- | --- | --- |
| `wizard` | object \| null | null |
| `wizard.accessMode` | enum: full \| enum: guarded \| null | null |
| `wizard.appRecommendations` | boolean \| null | null |
| `wizard.lastRunAt` | string \| null | null |
| `wizard.lastRunCommand` | string \| null | null |
| `wizard.lastRunCommit` | string \| null | null |
| `wizard.lastRunMode` | enum: local \| enum: remote \| null | null |
| `wizard.lastRunVersion` | string \| null | null |
| `wizard.securityAcknowledgedAt` | string \| null | null |

## worktreeAcceleration

| Option | Type | Default |
| --- | --- | --- |
| `worktreeAcceleration` | boolean \| null | null |

## worktreeMaxCount

| Option | Type | Default |
| --- | --- | --- |
| `worktreeMaxCount` | integer \| null | null |

## worktreeRoot

| Option | Type | Default |
| --- | --- | --- |
| `worktreeRoot` | string \| null | null |

