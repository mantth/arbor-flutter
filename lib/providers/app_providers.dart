import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/i18n.dart';
import '../core/server_profile.dart';
import '../services/arbor_api.dart';

const _kLangKey = 'arbor.lang';
const _kThemeKey = 'arbor.theme';
const _kServersKey = 'arbor.servers';
const _kActiveServerKey = 'arbor.active_server_id';
const _kSendShortcutKey = 'arbor.send_shortcut';
const _kPageSizeKey = 'arbor.page_size';
const _kActorNameKey = 'arbor.actor_name';
const _kDisabledPanelsKey = 'arbor.sidebar_disabled_panels';
const _kLeftSidebarWidthKey = 'arbor.left_sidebar_width';

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

class AppSettings {
  const AppSettings({
    this.lang = AppLang.zh,
    this.themeMode = ThemeMode.system,
    this.sendShortcut = 'enter',
    this.messagePageSize = 30,
    this.actorName = '',
    this.disabledSidebarPanels = const [],
    this.leftSidebarWidth = 272,
  });

  final AppLang lang;
  final ThemeMode themeMode;
  final String sendShortcut;
  final int messagePageSize;
  final String actorName;
  final List<String> disabledSidebarPanels;
  final double leftSidebarWidth;

  bool get sendOnEnter => sendShortcut != 'ctrl_enter';

  AppSettings copyWith({
    AppLang? lang,
    ThemeMode? themeMode,
    String? sendShortcut,
    int? messagePageSize,
    String? actorName,
    List<String>? disabledSidebarPanels,
    double? leftSidebarWidth,
  }) {
    return AppSettings(
      lang: lang ?? this.lang,
      themeMode: themeMode ?? this.themeMode,
      sendShortcut: sendShortcut ?? this.sendShortcut,
      messagePageSize: messagePageSize ?? this.messagePageSize,
      actorName: actorName ?? this.actorName,
      disabledSidebarPanels: disabledSidebarPanels ?? this.disabledSidebarPanels,
      leftSidebarWidth: leftSidebarWidth ?? this.leftSidebarWidth,
    );
  }
}

class AppSettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final rawLang = prefs.getString(_kLangKey);
    final rawTheme = prefs.getString(_kThemeKey);
    final pageSize = prefs.getInt(_kPageSizeKey) ?? 30;
    final rawPanels = prefs.getStringList(_kDisabledPanelsKey) ?? const <String>[];
    final width = prefs.getDouble(_kLeftSidebarWidthKey) ?? 272;
    return AppSettings(
      lang: rawLang == 'en' ? AppLang.en : AppLang.zh,
      themeMode: switch (rawTheme) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      sendShortcut: prefs.getString(_kSendShortcutKey) == 'ctrl_enter'
          ? 'ctrl_enter'
          : 'enter',
      messagePageSize: const [20, 30, 50, 80].contains(pageSize) ? pageSize : 30,
      actorName: prefs.getString(_kActorNameKey) ?? '',
      disabledSidebarPanels: rawPanels,
      leftSidebarWidth: width.clamp(220, 480).toDouble(),
    );
  }

  Future<void> setLang(AppLang lang) async {
    state = state.copyWith(lang: lang);
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_kLangKey, lang == AppLang.en ? 'en' : 'zh');
  }

  Future<void> toggleLang() =>
      setLang(state.lang == AppLang.zh ? AppLang.en : AppLang.zh);

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final prefs = ref.read(sharedPreferencesProvider);
    final val = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_kThemeKey, val);
  }

  Future<void> cycleThemeMode() {
    final next = switch (state.themeMode) {
      ThemeMode.system => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
    };
    return setThemeMode(next);
  }

  Future<void> setSendShortcut(String value) async {
    state = state.copyWith(sendShortcut: value);
    await ref.read(sharedPreferencesProvider).setString(_kSendShortcutKey, value);
  }

  Future<void> setMessagePageSize(int size) async {
    if (!const [20, 30, 50, 80].contains(size)) return;
    state = state.copyWith(messagePageSize: size);
    await ref.read(sharedPreferencesProvider).setInt(_kPageSizeKey, size);
  }

  Future<void> setActorName(String name) async {
    state = state.copyWith(actorName: name);
    await ref.read(sharedPreferencesProvider).setString(_kActorNameKey, name);
  }

  Future<void> setSidebarPanelEnabled(String panelId, bool enabled) async {
    final next = [...state.disabledSidebarPanels];
    if (enabled) {
      next.remove(panelId);
    } else if (!next.contains(panelId)) {
      next.add(panelId);
    }
    state = state.copyWith(disabledSidebarPanels: next);
    await ref.read(sharedPreferencesProvider).setStringList(_kDisabledPanelsKey, next);
  }

  Future<void> showAllSidebarPanels() async {
    state = state.copyWith(disabledSidebarPanels: const []);
    await ref.read(sharedPreferencesProvider).setStringList(_kDisabledPanelsKey, const []);
  }

  Future<void> setLeftSidebarWidth(double width) async {
    final clamped = width.clamp(220, 480).toDouble();
    state = state.copyWith(leftSidebarWidth: clamped);
    await ref.read(sharedPreferencesProvider).setDouble(_kLeftSidebarWidthKey, clamped);
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettings>(AppSettingsNotifier.new);

final stringsProvider = Provider<S>((ref) {
  final settings = ref.watch(appSettingsProvider);
  return S(settings.lang);
});

class ServerStoreState {
  const ServerStoreState({
    this.profiles = const [],
    this.activeProfileId,
  });

  final List<ServerProfile> profiles;
  final String? activeProfileId;

  ServerProfile? get activeProfile {
    if (activeProfileId == null) return null;
    for (final p in profiles) {
      if (p.id == activeProfileId) return p;
    }
    return null;
  }

  ServerStoreState copyWith({
    List<ServerProfile>? profiles,
    String? activeProfileId,
    bool clearActive = false,
  }) {
    return ServerStoreState(
      profiles: profiles ?? this.profiles,
      activeProfileId: clearActive ? null : (activeProfileId ?? this.activeProfileId),
    );
  }
}

class ServerStoreNotifier extends Notifier<ServerStoreState> {
  @override
  ServerStoreState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final profiles = ServerProfile.decodeList(prefs.getString(_kServersKey));
    final activeId = prefs.getString(_kActiveServerKey);
    final hasActive = activeId != null && profiles.any((p) => p.id == activeId);
    return ServerStoreState(
      profiles: profiles,
      activeProfileId: hasActive ? activeId : null,
    );
  }

  Future<void> _persist(ServerStoreState next) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_kServersKey, ServerProfile.encodeList(next.profiles));
    if (next.activeProfileId == null) {
      await prefs.remove(_kActiveServerKey);
    } else {
      await prefs.setString(_kActiveServerKey, next.activeProfileId!);
    }
  }

  Future<void> saveAndConnect(ServerProfile profile) async {
    final normalized = profile.copyWith(
      baseUrl: profile.normalizedBaseUrl,
      name: profile.name.trim().isEmpty
          ? profile.normalizedBaseUrl
          : profile.name.trim(),
    );
    final list = [...state.profiles];
    final idx = list.indexWhere((p) => p.id == normalized.id);
    if (idx >= 0) {
      list[idx] = normalized;
    } else {
      list.insert(0, normalized);
    }
    final next = ServerStoreState(profiles: list, activeProfileId: normalized.id);
    state = next;
    await _persist(next);
  }

  Future<void> selectProfile(String id) async {
    if (!state.profiles.any((p) => p.id == id)) return;
    final next = state.copyWith(activeProfileId: id);
    state = next;
    await _persist(next);
  }

  Future<void> deleteProfile(String id) async {
    final list = state.profiles.where((p) => p.id != id).toList();
    final clearActive = state.activeProfileId == id;
    final next = state.copyWith(profiles: list, clearActive: clearActive);
    state = next;
    await _persist(next);
  }

  Future<void> disconnect() async {
    final next = state.copyWith(clearActive: true);
    state = next;
    await _persist(next);
  }
}

final serverStoreProvider =
    NotifierProvider<ServerStoreNotifier, ServerStoreState>(ServerStoreNotifier.new);

final arborApiProvider = Provider<ArborApi?>((ref) {
  final profile = ref.watch(serverStoreProvider.select((s) => s.activeProfile));
  if (profile == null) return null;
  final actorName = ref.read(appSettingsProvider).actorName;
  return ArborApi(profile, actorName: actorName);
});
