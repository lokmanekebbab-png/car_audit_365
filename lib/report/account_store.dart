import 'package:flutter/foundation.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../account/cloud_backup.dart';
import '../l10n/l10n.dart';
import 'car_report.dart';
import 'local_vehicle_db.dart';

/// Paiement Chargily enregistré (affiché dans Facturation).
class Invoice {
  final String id;
  final DateTime date;
  final int amount;
  final int reports;
  final String method;

  const Invoice({
    required this.id,
    required this.date,
    required this.amount,
    required this.reports,
    required this.method,
  });

  factory Invoice.fromJson(Map<String, dynamic> j) => Invoice(
        id: j['id'] as String,
        date: DateTime.parse(j['date'] as String),
        amount: (j['amount'] as num).toInt(),
        reports: (j['reports'] as num).toInt(),
        method: j['method'] as String,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'amount': amount,
        'reports': reports,
        'method': method,
      };
}

class AccountState {
  final int credits;
  final List<CarReport> reports;
  final List<Invoice> invoices;
  final ThemeMode themeMode;

  /// null : langue du téléphone (français si non prise en charge).
  final AppLang? lang;

  /// Détection de chute / choc (écran « Tout va bien ? »).
  final bool fallDetection;
  final bool startupSound;

  /// Effet sonore radar pendant la recherche d'une voiture.
  final bool searchSound;

  /// VIN déjà payés sur le compte (serveur), même sans rapport sur ce téléphone.
  final Set<String> serverUnlocked;
  final bool loaded;

  const AccountState({
    this.credits = 0,
    this.reports = const [],
    this.invoices = const [],
    this.themeMode = kIsWeb ? ThemeMode.light : ThemeMode.system,
    this.lang,
    this.fallDetection = true,
    this.startupSound = true,
    this.searchSound = true,
    this.serverUnlocked = const {},
    this.loaded = false,
  });

  AccountState copyWith({
    int? credits,
    List<CarReport>? reports,
    List<Invoice>? invoices,
    ThemeMode? themeMode,
    AppLang? lang,
    bool clearLang = false,
    bool? fallDetection,
    bool? startupSound,
    bool? searchSound,
    Set<String>? serverUnlocked,
    bool? loaded,
  }) =>
      AccountState(
        credits: credits ?? this.credits,
        reports: reports ?? this.reports,
        invoices: invoices ?? this.invoices,
        themeMode: themeMode ?? this.themeMode,
        lang: clearLang ? null : (lang ?? this.lang),
        fallDetection: fallDetection ?? this.fallDetection,
        startupSound: startupSound ?? this.startupSound,
        searchSound: searchSound ?? this.searchSound,
        serverUnlocked: serverUnlocked ?? this.serverUnlocked,
        loaded: loaded ?? this.loaded,
      );

  bool isPaid(String vin) =>
      reportFor(vin) != null || serverUnlocked.contains(vin);

  CarReport? reportFor(String vin) {
    for (final r in reports) {
      if (r.vin == vin) return r;
    }
    return null;
  }
}

/// Crédits de rapports, rapports achetés, factures et thème, gardés sur
/// le téléphone et sauvegardés sur le compte (voir CloudBackup).
class AccountNotifier extends StateNotifier<AccountState> {
  static const _kCredits = 'acc_credits';
  static const _kReports = 'acc_reports';
  static const _kInvoices = 'acc_invoices';
  static const _kTheme = 'acc_theme';
  static const _kLang = 'acc_lang';
  static const _kFall = 'acc_fall_detection';
  static const kStartupSoundPref = 'acc_startup_sound';
  static const kSearchSoundPref = 'acc_search_sound';

  AccountNotifier({bool autoLoad = true}) : super(const AccountState()) {
    if (autoLoad) _loading = load();
  }

  Future<void>? _loading;

  /// Attend la lecture des données du téléphone.
  Future<void> ensureLoaded() async {
    if (state.loaded) return;
    await (_loading ??= load());
  }

  /// Fusionne la sauvegarde du compte avec le téléphone : les réglages du
  /// compte s'appliquent, rapports et factures sont réunis (sans doublon).
  Future<void> restoreFromCloud({
    CloudSettings? settings,
    List<CarReport> reports = const [],
    List<Invoice> invoices = const [],
  }) async {
    final vins = {for (final r in state.reports) r.vin};
    final ids = {for (final i in state.invoices) i.id};
    final allInvoices = [
      ...state.invoices,
      for (final i in invoices)
        if (!ids.contains(i.id)) i,
    ]..sort((a, b) => b.date.compareTo(a.date));
    state = state.copyWith(
      themeMode: settings?.themeMode,
      lang: settings?.lang,
      clearLang: settings != null && settings.lang == null,
      fallDetection: settings?.fallDetection,
      startupSound: settings?.startupSound,
      searchSound: settings?.searchSound,
      reports: [
        ...state.reports,
        for (final r in reports)
          if (!vins.contains(r.vin)) r,
      ],
      invoices: allInvoices,
      loaded: true,
    );
    await _save();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    List<T> list<T>(String key, T Function(Map<String, dynamic>) f) {
      final raw = p.getString(key);
      if (raw == null) return [];
      try {
        return (jsonDecode(raw) as List)
            .map((e) => f(Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (_) {
        return [];
      }
    }

    state = AccountState(
      credits: p.getInt(_kCredits) ?? 0,
      reports: list(_kReports, CarReport.fromJson),
      invoices: list(_kInvoices, Invoice.fromJson),
      themeMode:
          ThemeMode.values.firstWhere((m) => m.name == p.getString(_kTheme),
              // Site web : thème clair par défaut, le sombre reste au choix.
              orElse: () => kIsWeb ? ThemeMode.light : ThemeMode.system),
      lang: AppLang.values
          .where((l) => l.name == p.getString(_kLang))
          .firstOrNull,
      fallDetection: p.getBool(_kFall) ?? true,
      startupSound: p.getBool(kStartupSoundPref) ?? true,
      searchSound: p.getBool(kSearchSoundPref) ?? true,
      loaded: true,
    );
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kCredits, state.credits);
    await p.setString(
        _kReports, jsonEncode(state.reports.map((r) => r.toJson()).toList()));
    await p.setString(
        _kInvoices, jsonEncode(state.invoices.map((i) => i.toJson()).toList()));
    await p.setString(_kTheme, state.themeMode.name);
    await p.setBool(_kFall, state.fallDetection);
    await p.setBool(kStartupSoundPref, state.startupSound);
    await p.setBool(kSearchSoundPref, state.searchSound);
    if (state.lang == null) {
      await p.remove(_kLang);
    } else {
      await p.setString(_kLang, state.lang!.name);
    }
  }

  /// Paiement confirmé par Chargily : ajoute les crédits et la facture.
  /// Un même paiement n'est jamais compté deux fois.
  Future<void> addPurchase(Invoice invoice) async {
    if (state.invoices.any((i) => i.id == invoice.id)) return;
    state = state.copyWith(
      credits: state.credits + invoice.reports,
      invoices: [invoice, ...state.invoices],
    );
    await _save();
  }

  /// Utilise un crédit et garde le rapport. Renvoie false sans crédit.
  /// Avec [serverCredits], le serveur a déjà débloqué le VIN : on garde le
  /// rapport et on affiche le solde renvoyé par le serveur.
  Future<bool> unlockReport(CarReport report, {int? serverCredits}) async {
    final existing = state.reportFor(report.vin);
    if (serverCredits == null && existing == null && state.credits <= 0) {
      return false;
    }
    final others = state.reports.where((r) => r.vin != report.vin).toList();
    state = state.copyWith(
      credits: serverCredits ??
          (existing == null ? state.credits - 1 : state.credits),
      reports: [report, ...others],
    );
    await _save();
    return true;
  }

  /// Rapport déjà acheté dont le VIN est dans la base CarAudit365 : on le
  /// reconstruit à partir de la base (photos, sinistres, kilométrage à jour)
  /// au lieu d'afficher l'ancienne version gardée sur le téléphone. Gratuit.
  Future<CarReport> withLatestBaseData(CarReport r) async {
    if (r.isSample) return r;
    final local = await LocalVehicleDb.instance.byVin(r.vin);
    if (local == null) return r;
    final fresh = local.toReport(recalls: r.recalls, stolen: r.stolen);
    state = state.copyWith(reports: [
      for (final x in state.reports) x.vin == r.vin ? fresh : x,
    ]);
    await _save();
    return fresh;
  }

  /// Solde et VIN déjà payés, lus sur le serveur (compte Google).
  Future<void> setServerCredits(int credits, {List<String>? unlocked}) async {
    state = state.copyWith(
        credits: credits,
        serverUnlocked: unlocked == null ? null : Set.unmodifiable(unlocked));
    await _save();
  }

  /// Paiement confirmé par le serveur : facture locale + solde du serveur.
  Future<void> addServerPurchase(Invoice invoice, int credits) async {
    final invoices = state.invoices.any((i) => i.id == invoice.id)
        ? state.invoices
        : [invoice, ...state.invoices];
    state = state.copyWith(credits: credits, invoices: invoices);
    await _save();
  }

  Future<void> setLang(AppLang? lang) async {
    state = state.copyWith(lang: lang, clearLang: lang == null);
    await _save();
  }

  Future<void> setFallDetection(bool on) async {
    state = state.copyWith(fallDetection: on);
    await _save();
  }

  Future<void> setStartupSound(bool on) async {
    state = state.copyWith(startupSound: on);
    await _save();
  }

  Future<void> setSearchSound(bool on) async {
    state = state.copyWith(searchSound: on);
    await _save();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _save();
  }
}

final accountProvider = StateNotifierProvider<AccountNotifier, AccountState>(
    (ref) => AccountNotifier());
