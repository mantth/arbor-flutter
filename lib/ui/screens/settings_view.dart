import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n.dart';
import '../../core/server_profile.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/workspace_provider.dart';
import '../../services/arbor_api.dart';
import '../widgets/app_components.dart';

class SettingsView extends ConsumerStatefulWidget {
  const SettingsView({super.key, this.leadingMenuButton});

  final Widget? leadingMenuButton;

  @override
  ConsumerState<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends ConsumerState<SettingsView> {
  final _actorCtrl = TextEditingController();
  final _mcpPortCtrl = TextEditingController(text: '18080');
  bool _actorInitialized = false;

  MCPSettings? _mcp;
  List<DetectedRuntime> _runtimes = const [];
  List<IDEClientInfo> _ideClients = const [];
  bool _scanning = false;
  bool _mcpSaving = false;
  String _mcpMode = 'random';
  String? _mcpError;
  String? _mcpSavedNotice;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scanLocal());
  }

  @override
  void dispose() {
    _actorCtrl.dispose();
    _mcpPortCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanLocal() async {
    final api = ref.read(arborApiProvider);
    if (api == null) return;
    setState(() => _scanning = true);
    try {
      final results = await Future.wait([
        api.listLocalRuntimes().catchError((_) => const <DetectedRuntime>[]),
        api.listIDEClients().catchError((_) => const <IDEClientInfo>[]),
        api.getMCPSettings().then<MCPSettings?>((v) => v).catchError((_) => null),
      ]);
      if (!mounted) return;
      final mcp = results[2] as MCPSettings?;
      setState(() {
        _runtimes = results[0] as List<DetectedRuntime>;
        _ideClients = results[1] as List<IDEClientInfo>;
        _mcp = mcp ?? _mcp;
        if (mcp != null) {
          _mcpMode = mcp.fixed ? 'fixed' : 'random';
          if (mcp.port > 0) _mcpPortCtrl.text = '${mcp.port}';
        }
        _scanning = false;
      });
    } catch (_) {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _saveMcp() async {
    final api = ref.read(arborApiProvider);
    if (api == null) return;
    int port = 0;
    if (_mcpMode == 'fixed') {
      port = int.tryParse(_mcpPortCtrl.text.trim()) ?? 0;
      if (port < 1024 || port > 65535) {
        setState(() => _mcpError = '1024 - 65535');
        return;
      }
    }
    setState(() {
      _mcpSaving = true;
      _mcpError = null;
      _mcpSavedNotice = null;
    });
    try {
      final updated = await api.updateMCPSettings(port);
      if (!mounted) return;
      setState(() {
        _mcp = updated;
        _mcpSaving = false;
        _mcpSavedNotice = '✓';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _mcpError = e.toString();
        _mcpSaving = false;
      });
    }
  }

  Future<void> _showProfileDialog(ServerProfile? editing) async {
    final store = ref.read(serverStoreProvider.notifier);
    final s = ref.read(stringsProvider);
    final nameCtrl = TextEditingController(text: editing?.name ?? '');
    final urlCtrl = TextEditingController(
      text: editing?.baseUrl ?? 'http://127.0.0.1:8090',
    );
    final tokenCtrl = TextEditingController(text: editing?.token ?? '');
    var testing = false;
    var connecting = false;
    String? status;
    var isError = false;
    await showAppModal<void>(
      context,
      builder: (ctx, isSheet) => StatefulBuilder(
        builder: (ctx, setModalState) {
          Future<void> test() async {
            setModalState(() {
              testing = true;
              status = null;
              isError = false;
            });
            try {
              final draft = ServerProfile(
                id: editing?.id ?? DateTime.now().microsecondsSinceEpoch.toRadixString(36),
                name: nameCtrl.text.trim(),
                baseUrl: urlCtrl.text.trim(),
                token: tokenCtrl.text.trim(),
              );
              final api = ArborApi(draft);
              final health = await api.health();
              await api.me();
              setModalState(() {
                testing = false;
                status = '${health.status.toUpperCase()} · ${health.dbDriver} · ${health.brokerBackend}';
              });
            } catch (e) {
              setModalState(() {
                testing = false;
                isError = true;
                status = e.toString();
              });
            }
          }

          Future<void> connect() async {
            setModalState(() {
              connecting = true;
              status = null;
              isError = false;
            });
            try {
              final draft = ServerProfile(
                id: editing?.id ?? DateTime.now().microsecondsSinceEpoch.toRadixString(36),
                name: nameCtrl.text.trim(),
                baseUrl: urlCtrl.text.trim(),
                token: tokenCtrl.text.trim(),
              );
              final api = ArborApi(draft);
              await api.health();
              await api.me();
              await store.saveAndConnect(draft);
              if (ctx.mounted) Navigator.of(ctx).pop();
            } catch (e) {
              setModalState(() {
                connecting = false;
                isError = true;
                status = e.toString();
              });
            }
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppModalHeader(
                title: editing == null ? s.t('serverConnections') : s.t('edit'),
                icon: Icons.dns_outlined,
                onClose: () => Navigator.of(ctx).pop(),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: nameCtrl,
                        decoration: InputDecoration(hintText: s.serverName),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: urlCtrl,
                        decoration: InputDecoration(hintText: s.serverUrl),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: tokenCtrl,
                        obscureText: true,
                        decoration: InputDecoration(hintText: s.accessToken),
                      ),
                      if (status != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          status!,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isError
                                ? ArborColors.of(ctx).rose
                                : ArborColors.of(ctx).emerald,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AppButton(
                            label: s.cancel,
                            tone: AppButtonTone.ghost,
                            compact: true,
                            onPressed: () => Navigator.of(ctx).pop(),
                          ),
                          const SizedBox(width: 8),
                          AppButton(
                            label: s.testConnection,
                            tone: AppButtonTone.secondary,
                            compact: true,
                            loading: testing,
                            onPressed: (testing || connecting) ? null : test,
                          ),
                          const SizedBox(width: 8),
                          AppButton(
                            label: s.connect,
                            compact: true,
                            loading: connecting,
                            onPressed: (testing || connecting) ? null : connect,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
    nameCtrl.dispose();
    urlCtrl.dispose();
    tokenCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final settings = ref.watch(appSettingsProvider);
    final store = ref.watch(serverStoreProvider);
    final ws = ref.watch(workspaceProvider);
    final c = ArborColors.of(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = screenWidth < 768 ? 12.0 : 24.0;
    if (!_actorInitialized) {
      _actorInitialized = true;
      _actorCtrl.text = settings.actorName;
    }

    Widget sectionCard({
      required IconData icon,
      required String title,
      Widget? trailing,
      required Widget child,
    }) {
      return AppCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: c.textMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      );
    }

    Widget segmented(List<({String value, String label})> options, String value, ValueChanged<String> onPick) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final option in options)
            Material(
              color: option.value == value ? c.accentSoft : c.controlBg,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.md),
                onTap: () => onPick(option.value),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Text(
                    option.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: option.value == value ? FontWeight.w600 : FontWeight.w500,
                      color: option.value == value ? c.accentSoftText : c.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    }

    final enabledPanelCount = 2 - settings.disabledSidebarPanels.where((id) => id == 'terminal' || id == 'file-diff').length;

    return Column(
      children: [
        PageHeader(
          title: s.t('navSettings'),
          icon: Icons.settings_outlined,
          leading: widget.leadingMenuButton,
          trailing: [
            AppIconButton(
              icon: Icons.refresh_rounded,
              tooltip: s.refresh,
              onTap: () {
                ref.read(workspaceProvider.notifier).refreshAll();
                _scanLocal();
              },
            ),
          ],
        ),
        Expanded(
          child: Container(
            color: c.canvas,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(horizontalPad, 4, horizontalPad, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1024),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      sectionCard(
                        icon: Icons.dns_outlined,
                        title: s.t('serverConnections'),
                        trailing: AppButton(
                          label: s.createBtn,
                          icon: Icons.add_rounded,
                          compact: true,
                          onPressed: () => _showProfileDialog(null),
                        ),
                        child: Column(
                          children: [
                            for (final profile in store.profiles) ...[
                              AppCard(
                                color: profile.id == store.activeProfileId
                                    ? c.accentSoft
                                    : c.controlBg,
                                radius: AppRadius.lg,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.dns_outlined,
                                      size: 16,
                                      color: profile.id == store.activeProfileId
                                          ? c.accentSoftText
                                          : c.textMuted,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            profile.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                              color: c.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            profile.normalizedBaseUrl,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontFamily: ArborFonts.mono,
                                              fontFamilyFallback: ArborFonts.monoFallback,
                                              color: c.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (profile.id == store.activeProfileId)
                                      PillBadge(text: s.t('live'), color: c.emerald.withValues(alpha: 0.15), textColor: c.emerald),
                                    AppIconButton(
                                      icon: Icons.edit_outlined,
                                      tooltip: s.edit,
                                      onTap: () => _showProfileDialog(profile),
                                    ),
                                    AppIconButton(
                                      icon: Icons.delete_outline_rounded,
                                      tooltip: s.delete,
                                      color: c.rose,
                                      onTap: () async {
                                        if (await showAppConfirm(
                                          context,
                                          title: s.delete,
                                          message: s.confirmDelete(profile.name),
                                          confirmLabel: s.delete,
                                          cancelLabel: s.cancel,
                                          danger: true,
                                        )) {
                                          await ref
                                              .read(serverStoreProvider.notifier)
                                              .deleteProfile(profile.id);
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            if (store.profiles.isEmpty)
                              Text(
                                s.savedServers,
                                style: TextStyle(fontSize: 12, color: c.textMuted),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      sectionCard(
                        icon: Icons.cable_rounded,
                        title: s.t('mcpTitle'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_mcp?.mcpUrl.isNotEmpty == true)
                              Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                decoration: BoxDecoration(
                                  color: c.controlBg,
                                  borderRadius: BorderRadius.circular(AppRadius.sm),
                                ),
                                child: SelectableText(
                                  _mcp!.mcpUrl,
                                  style: TextStyle(fontSize: 11.5, fontFamily: ArborFonts.mono, fontFamilyFallback: ArborFonts.monoFallback, color: c.textSecondary),
                                ),
                              ),
                            segmented(
                              const [
                                (value: 'random', label: '随机端口'),
                                (value: 'fixed', label: '固定端口'),
                              ],
                              _mcpMode,
                              (v) => setState(() {
                                _mcpMode = v;
                                _mcpError = null;
                                if (v == 'fixed' && _mcpPortCtrl.text.isEmpty) {
                                  _mcpPortCtrl.text = '18080';
                                }
                              }),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _mcpPortCtrl,
                                    enabled: _mcpMode == 'fixed' && !_mcpSaving,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(hintText: '1024 - 65535'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                AppButton(
                                  label: _mcpSavedNotice ?? s.save,
                                  compact: true,
                                  loading: _mcpSaving,
                                  onPressed: _mcpSaving ? null : _saveMcp,
                                ),
                              ],
                            ),
                            if (_mcpError != null || (_mcp?.fallbackError.isNotEmpty ?? false)) ...[
                              const SizedBox(height: 8),
                              ErrorBanner(message: _mcpError ?? _mcp!.fallbackError),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      sectionCard(
                        icon: Icons.palette_outlined,
                        title: s.t('appearanceLanguage'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.t('themeLabel'), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary)),
                            const SizedBox(height: 8),
                            segmented(
                              const [
                                (value: 'system', label: '跟随系统'),
                                (value: 'light', label: '浅色'),
                                (value: 'dark', label: '深色'),
                              ],
                              switch (settings.themeMode) {
                                ThemeMode.light => 'light',
                                ThemeMode.dark => 'dark',
                                ThemeMode.system => 'system',
                              },
                              (v) {
                                ref.read(appSettingsProvider.notifier).setThemeMode(
                                      switch (v) {
                                        'light' => ThemeMode.light,
                                        'dark' => ThemeMode.dark,
                                        _ => ThemeMode.system,
                                      },
                                    );
                              },
                            ),
                            const SizedBox(height: 14),
                            Text(s.t('languageLabel'), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary)),
                            const SizedBox(height: 8),
                            segmented(
                              const [
                                (value: 'zh', label: '简体中文'),
                                (value: 'en', label: 'English'),
                              ],
                              settings.lang.name,
                              (v) => ref.read(appSettingsProvider.notifier).setLang(
                                    v == 'en' ? AppLang.en : AppLang.zh,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      sectionCard(
                        icon: Icons.keyboard_outlined,
                        title: s.t('collaborationSection'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(s.t('displayNameLabel'), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary)),
                            const SizedBox(height: 6),
                            TextField(
                              controller: _actorCtrl,
                              decoration: const InputDecoration(hintText: 'Human Commander'),
                              onSubmitted: (v) => ref.read(appSettingsProvider.notifier).setActorName(v.trim()),
                              onTapOutside: (_) {
                                FocusScope.of(context).unfocus();
                                ref.read(appSettingsProvider.notifier).setActorName(_actorCtrl.text.trim());
                              },
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(s.t('sendShortcutLabel'), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary)),
                                      const SizedBox(height: 6),
                                      AppSelect<String>(
                                        value: settings.sendShortcut,
                                        options: const [
                                          AppSelectOption(value: 'enter', label: 'Enter / Shift+Enter'),
                                          AppSelectOption(value: 'ctrl_enter', label: 'Ctrl/⌘+Enter / Enter'),
                                        ],
                                        onChanged: (v) => ref.read(appSettingsProvider.notifier).setSendShortcut(v),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(s.t('messagePageSizeLabel'), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary)),
                                      const SizedBox(height: 6),
                                      AppSelect<int>(
                                        value: settings.messagePageSize,
                                        options: const [
                                          AppSelectOption(value: 20, label: '20'),
                                          AppSelectOption(value: 30, label: '30'),
                                          AppSelectOption(value: 50, label: '50'),
                                          AppSelectOption(value: 80, label: '80'),
                                        ],
                                        onChanged: (v) => ref.read(appSettingsProvider.notifier).setMessagePageSize(v),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      sectionCard(
                        icon: Icons.extension_outlined,
                        title: s.t('pluginsTitle'),
                        trailing: AppButton(
                          label: s.t('pluginsEnableAll'),
                          compact: true,
                          tone: AppButtonTone.ghost,
                          onPressed: settings.disabledSidebarPanels.isEmpty
                              ? null
                              : () => ref.read(appSettingsProvider.notifier).showAllSidebarPanels(),
                        ),
                        child: Column(
                          children: [
                            for (final panel in const [
                              (id: 'terminal', labelKey: 'navTerminal', icon: Icons.terminal_rounded),
                              (id: 'file-diff', labelKey: 'navFileDiff', icon: Icons.difference_outlined),
                            ])
                              Builder(builder: (context) {
                                final enabled = !settings.disabledSidebarPanels.contains(panel.id);
                                final isLast = enabled && enabledPanelCount <= 1;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: AppCard(
                                    color: enabled ? c.controlBg : c.controlBg.withValues(alpha: 0.5),
                                    radius: AppRadius.lg,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                    child: Row(
                                      children: [
                                        Icon(panel.icon, size: 17, color: enabled ? c.accent : c.textMuted),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            s.t(panel.labelKey),
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                              color: c.textPrimary,
                                            ),
                                          ),
                                        ),
                                        Switch.adaptive(
                                          value: enabled,
                                          onChanged: isLast
                                              ? null
                                              : (v) => ref
                                                  .read(appSettingsProvider.notifier)
                                                  .setSidebarPanelEnabled(panel.id, v),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      sectionCard(
                        icon: Icons.memory_rounded,
                        title: s.t('systemStatus'),
                        trailing: AppButton(
                          label: s.t('rescan'),
                          icon: Icons.refresh_rounded,
                          compact: true,
                          tone: AppButtonTone.ghost,
                          loading: _scanning,
                          onPressed: _scanning ? null : _scanLocal,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _statusTile(context, 'WebSocket', ws.wsConnected ? s.t('live') : s.offline, ok: ws.wsConnected),
                                _statusTile(context, 'Database', ws.health?.dbDriver ?? '-'),
                                _statusTile(context, 'Event Bus', ws.health?.brokerBackend ?? '-'),
                                _statusTile(context, 'Token', store.activeProfile?.token.isNotEmpty == true ? '${store.activeProfile!.token.substring(0, store.activeProfile!.token.length.clamp(0, 10))}...' : '-'),
                              ],
                            ),
                            if (_runtimes.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final rt in _runtimes)
                                    AppCard(
                                      color: c.controlBg,
                                      radius: AppRadius.lg,
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            rt.available ? Icons.check_circle_outline_rounded : Icons.cancel_outlined,
                                            size: 14,
                                            color: rt.available ? c.emerald : c.textMuted,
                                          ),
                                          const SizedBox(width: 6),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(rt.label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textPrimary)),
                                              Text(
                                                rt.available ? (rt.version.isNotEmpty ? rt.version : rt.binaryPath) : s.t('notFound'),
                                                style: TextStyle(fontSize: 10, fontFamily: ArborFonts.mono, fontFamilyFallback: ArborFonts.monoFallback, color: c.textMuted),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ],
                            if (_ideClients.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  for (final client in _ideClients)
                                    PillBadge(
                                      text: '${client.label} · ${client.exists ? 'configured' : client.detected ? 'detected' : 'not found'}',
                                      color: c.controlBg,
                                      textColor: c.textSecondary,
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _statusTile(BuildContext context, String label, String value, {bool? ok}) {
    final c = ArborColors.of(context);
    return Container(
      width: 150,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: c.controlBg,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 10.5, color: c.textMuted)),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontFamily: ArborFonts.mono,
              fontFamilyFallback: ArborFonts.monoFallback,
              fontWeight: FontWeight.w600,
              color: ok == false ? c.rose : c.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
