import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n.dart';
import '../../core/server_profile.dart';
import '../../providers/app_providers.dart';
import '../../services/arbor_api.dart';

class ConnectScreen extends ConsumerStatefulWidget {
  const ConnectScreen({super.key});

  @override
  ConsumerState<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends ConsumerState<ConnectScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _urlCtrl = TextEditingController(text: 'http://127.0.0.1:8090');
  final _tokenCtrl = TextEditingController();

  bool _obscureToken = true;
  bool _testing = false;
  bool _connecting = false;
  String? _statusMessage;
  bool _statusIsError = false;
  String? _editingProfileId;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _urlCtrl.dispose();
    _tokenCtrl.dispose();
    super.dispose();
  }

  ServerProfile _buildDraftProfile() {
    final id = _editingProfileId ??
        DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    return ServerProfile(
      id: id,
      name: _nameCtrl.text.trim(),
      baseUrl: _urlCtrl.text.trim(),
      token: _tokenCtrl.text.trim(),
    );
  }

  Future<bool> _verifyProfile(ServerProfile profile) async {
    final api = ArborApi(profile);
    final health = await api.health();
    await api.me();
    setState(() {
      _statusIsError = false;
      _statusMessage =
          '${health.status.toUpperCase()} · ${health.dbDriver} · ${health.brokerBackend}';
    });
    return true;
  }

  Future<void> _handleTest() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _testing = true;
      _statusMessage = null;
    });
    try {
      await _verifyProfile(_buildDraftProfile());
    } catch (e) {
      setState(() {
        _statusIsError = true;
        _statusMessage = e.toString();
      });
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _handleConnect() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _connecting = true;
      _statusMessage = null;
    });
    try {
      final profile = _buildDraftProfile();
      await _verifyProfile(profile);
      await ref.read(serverStoreProvider.notifier).saveAndConnect(profile);
    } catch (e) {
      setState(() {
        _statusIsError = true;
        _statusMessage = e.toString();
      });
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  void _fillFromProfile(ServerProfile profile) {
    setState(() {
      _editingProfileId = profile.id;
      _nameCtrl.text = profile.name;
      _urlCtrl.text = profile.baseUrl;
      _tokenCtrl.text = profile.token;
      _statusMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final settings = ref.watch(appSettingsProvider);
    final store = ref.watch(serverStoreProvider);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/icon.png', width: 28, height: 28),
            const SizedBox(width: 8),
            Text(s.appTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: settings.lang == AppLang.zh ? 'English' : '中文',
            onPressed: () => ref.read(appSettingsProvider.notifier).toggleLang(),
            icon: const Icon(Icons.translate_rounded, size: 20),
          ),
          IconButton(
            tooltip: settings.themeMode.name,
            onPressed: () =>
                ref.read(appSettingsProvider.notifier).cycleThemeMode(),
            icon: Icon(
              switch (settings.themeMode) {
                ThemeMode.light => Icons.light_mode_rounded,
                ThemeMode.dark => Icons.dark_mode_rounded,
                ThemeMode.system => Icons.brightness_auto_rounded,
              },
              size: 20,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            s.connectTitle,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 20),
                          TextFormField(
                            controller: _nameCtrl,
                            decoration: InputDecoration(
                              labelText: s.serverName,
                              hintText: 'Local Arbor',
                              prefixIcon: const Icon(Icons.label_outline_rounded, size: 18),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _urlCtrl,
                            keyboardType: TextInputType.url,
                            decoration: InputDecoration(
                              labelText: s.serverUrl,
                              hintText: 'http://127.0.0.1:8090',
                              prefixIcon: const Icon(Icons.link_rounded, size: 18),
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return s.serverUrl;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _tokenCtrl,
                            obscureText: _obscureToken,
                            decoration: InputDecoration(
                              labelText: s.accessToken,
                              hintText: 'Bearer token',
                              prefixIcon: const Icon(Icons.key_rounded, size: 18),
                              suffixIcon: IconButton(
                                onPressed: () =>
                                    setState(() => _obscureToken = !_obscureToken),
                                icon: Icon(
                                  _obscureToken
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                          if (_statusMessage != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: (_statusIsError
                                        ? cs.error
                                        : const Color(0xFF10B981))
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: (_statusIsError
                                          ? cs.error
                                          : const Color(0xFF10B981))
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                _statusMessage!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: _statusIsError
                                      ? cs.error
                                      : const Color(0xFF059669),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              OutlinedButton(
                                onPressed: (_testing || _connecting)
                                    ? null
                                    : _handleTest,
                                child: _testing
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(s.testConnection),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: FilledButton(
                                  onPressed: (_testing || _connecting)
                                      ? null
                                      : _handleConnect,
                                  child: _connecting
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : Text(s.connect),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (store.profiles.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text(
                    s.savedServers,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Column(
                      children: [
                        for (var i = 0; i < store.profiles.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          ListTile(
                            leading: Icon(Icons.dns_rounded, color: cs.primary),
                            title: Text(
                              store.profiles[i].name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              store.profiles[i].normalizedBaseUrl,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () => ref
                                .read(serverStoreProvider.notifier)
                                .selectProfile(store.profiles[i].id),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Edit',
                                  icon: const Icon(Icons.edit_outlined, size: 18),
                                  onPressed: () =>
                                      _fillFromProfile(store.profiles[i]),
                                ),
                                IconButton(
                                  tooltip: s.remove,
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: cs.error,
                                  ),
                                  onPressed: () => ref
                                      .read(serverStoreProvider.notifier)
                                      .deleteProfile(store.profiles[i].id),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
