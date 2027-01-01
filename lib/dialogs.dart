part of 'main.dart';

// Result-display preferences are edited only in Global settings.
class _ResultDisplayModePicker extends StatelessWidget {
  final _CalculatorScreenState parent;
  final VoidCallback? onChanged;

  const _ResultDisplayModePicker({required this.parent, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final m in ResultDisplayMode.values)
          RadioListTile<ResultDisplayMode>(
            title: Text(
              parent._resultDisplayModeName(m),
              semanticsLabel: parent._s(
                'Vzhled výsledkového displeje: ${parent._resultDisplayModeName(m)}',
                'Result display appearance: ${parent._resultDisplayModeName(m)}',
              ),
            ),
            value: m,
            groupValue: parent._globalResultDisplayMode,
            onChanged: (v) async {
              if (v == null) return;
              if (!await parent._updateGlobalSettingsWith(
                (s) => s.copyWith(resultDisplayMode: v),
              )) {
                return;
              }
              onChanged?.call();
              await parent.announceEvent(
                parent._s(
                  'Vzhled výsledkového displeje změněn na ${parent._resultDisplayModeName(v)}.',
                  'Result display appearance changed to ${parent._resultDisplayModeName(v)}.',
                ),
                category: SpeechCategory.settings,
                interruptCurrentSpeech: true,
              );
            },
          ),
      ],
    );
  }
}

class _ResultNotationPreferencePicker extends StatelessWidget {
  final _CalculatorScreenState parent;
  final VoidCallback? onChanged;

  const _ResultNotationPreferencePicker({required this.parent, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final p in ResultNotationPreference.values)
          RadioListTile<ResultNotationPreference>(
            title: Text(
              parent._resultNotationPreferenceName(p),
              semanticsLabel: parent._s(
                'Výchozí tvar výsledku: ${parent._resultNotationPreferenceName(p)}',
                'Default result notation: ${parent._resultNotationPreferenceName(p)}',
              ),
            ),
            value: p,
            groupValue: parent._resultNotationPreference,
            onChanged: (v) async {
              if (v == null) return;
              parent.setGlobalResultNotationPreference(v);
              await parent.announceEvent(
                parent._s(
                  'Výchozí tvar výsledku změněn na ${parent._resultNotationPreferenceName(v)}.',
                  'Default result notation changed to ${parent._resultNotationPreferenceName(v)}.',
                ),
                category: SpeechCategory.settings,
                interruptCurrentSpeech: true,
              );
              onChanged?.call();
            },
          ),
      ],
    );
  }
}

class _ResultDisplayAppearanceSection extends StatelessWidget {
  final _CalculatorScreenState parent;
  final VoidCallback? onChanged;

  const _ResultDisplayAppearanceSection({required this.parent, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            parent._l10n.resultDisplayTitle,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        _ResultDisplayModePicker(parent: parent, onChanged: onChanged),
        const Divider(),
        Semantics(
          header: true,
          child: Text(
            parent._l10n.resultNotationPreferenceTitle,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        _ResultNotationPreferencePicker(parent: parent, onChanged: onChanged),
        const Divider(),
        Semantics(
          header: true,
          child: Text(
            parent._l10n.historyExactResultFormat,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final f in HistoryExactFormat.values)
              RadioListTile<HistoryExactFormat>(
                title: Text(
                  parent._historyExactFormatName(f),
                  semanticsLabel: parent._s(
                    'Formát přesného výsledku v historii: ${parent._historyExactFormatName(f)}',
                    'Exact result format in history: ${parent._historyExactFormatName(f)}',
                  ),
                ),
                value: f,
                groupValue: parent._historyExactFormat,
                onChanged: (v) async {
                  if (v == null) return;
                  parent.setHistoryExactFormat(v);
                  await parent.announceEvent(
                    parent._s(
                      'Formát přesného výsledku v historii změněn na ${parent._historyExactFormatName(v)}.',
                      'Exact result format in history changed to ${parent._historyExactFormatName(v)}.',
                    ),
                    category: SpeechCategory.settings,
                    interruptCurrentSpeech: true,
                  );
                  onChanged?.call();
                },
              ),
          ],
        ),
        const Divider(),
        Semantics(
          header: true,
          child: Text(
            parent._l10n.fractionVoiceAnnouncement,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        SwitchListTile(
          title: Text(parent._l10n.announceAvailableFraction),
          subtitle: Text(parent._l10n.fractionAnnouncementDescription),
          value: parent._announceFractionAvailability,
          onChanged: (v) {
            parent.setGlobalAnnounceFractionAvailability(v);
            parent.say(
              parent._s(
                v
                    ? 'Upozorňování na zlomek zapnuto'
                    : 'Upozorňování na zlomek vypnuto',
                v
                    ? 'Announce fraction availability on'
                    : 'Announce fraction availability off',
              ),
            );
            onChanged?.call();
          },
        ),
      ],
    );
  }
}

class _GlobalSettingsControls extends StatelessWidget {
  final _CalculatorScreenState parent;
  final VoidCallback onChanged;

  const _GlobalSettingsControls({
    required this.parent,
    required this.onChanged,
  });

  Future<void> _update(
    GlobalSettings Function(GlobalSettings current) update,
    String announcement,
  ) async {
    final previousScreenReaderMode = parent._screenReaderMode;
    if (await parent._updateGlobalSettingsWith(update)) {
      onChanged();
      // Režim Auto závisí na asynchronní platformní detekci. Počkat na její
      // dokončení před potvrzením, aby se událost neposlala starým kanálem.
      if (previousScreenReaderMode != parent._screenReaderMode &&
          parent._screenReaderMode == ScreenReaderMode.auto) {
        await parent._refreshAccessibilityState();
      }
      unawaited(
        parent.announceEvent(
          announcement,
          category: SpeechCategory.settings,
          interruptCurrentSpeech: true,
        ),
      );
    }
    // Při neúspěchu ukládání už chybovou hlášku publikuje
    // _updateGlobalSettings (rollback) – zde nic dalšího nehlásíme,
    // aby nevznikla duplicitní oznámení.
  }

  String _screenReaderModeName(ScreenReaderMode mode) {
    switch (mode) {
      case ScreenReaderMode.auto:
        return parent._l10n.screenReaderAutoLabel;
      case ScreenReaderMode.on:
        return parent._l10n.screenReaderOnLabel;
      case ScreenReaderMode.off:
        return parent._l10n.screenReaderOffLabel;
    }
  }

  Widget _stepper(
    BuildContext context, {
    required String label,
    required double value,
    required String decreaseLabel,
    required String increaseLabel,
    required ValueChanged<double> onDelta,
  }) {
    return Row(
      children: [
        Expanded(child: Text('$label: ${(value * 100).round()}%')),
        IconButton(
          tooltip: decreaseLabel,
          onPressed: () => onDelta(-0.1),
          icon: const Icon(Icons.remove),
        ),
        IconButton(
          tooltip: increaseLabel,
          onPressed: () => onDelta(0.1),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!parent._globalSettingsReady) {
      return Text(parent._l10n.globalSettingsRestoring);
    }
    final settings = parent._globalSettings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(parent._l10n.themeTitle)),
        SegmentedButton<ThemeMode>(
          segments: [
            ButtonSegment(
              value: ThemeMode.light,
              label: Text(parent._l10n.themeLightLabel),
            ),
            ButtonSegment(
              value: ThemeMode.dark,
              label: Text(parent._l10n.themeDarkLabel),
            ),
          ],
          selected: {settings.themeMode},
          showSelectedIcon: false,
          onSelectionChanged: (selected) => _update(
            (s) => s.copyWith(themeMode: selected.first),
            parent._l10n.themeSet(
              selected.first == ThemeMode.dark
                  ? parent._l10n.themeDark
                  : parent._l10n.themeLight,
            ),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<CalculatorMode>(
          decoration: InputDecoration(
            labelText: parent._s(
              'Výchozí režim po spuštění',
              'Default startup mode',
            ),
          ),
          value: parent._defaultMode,
          items: [
            for (final mode in CalculatorMode.values)
              DropdownMenuItem<CalculatorMode>(
                value: mode,
                child: Text(parent._getModeName(mode)),
              ),
          ],
          onChanged: (mode) {
            if (mode == null || mode == parent._defaultMode) return;
            parent._setDefaultMode(mode);
            onChanged();
            unawaited(
              parent.announceEvent(
                parent._s(
                  'Výchozí režim po spuštění: ${parent._getModeName(mode)}',
                  'Default startup mode: ${parent._getModeName(mode)}',
                ),
                category: SpeechCategory.settings,
                interruptCurrentSpeech: true,
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<ElectricianCalculation>(
          decoration: InputDecoration(
            labelText: parent._s(
              'Výchozí výpočet v režimu Elektro',
              'Default calculation in Electrician mode',
            ),
            helperText: parent._s(
              'Použije se při příštím spuštění aplikace.',
              'Used the next time the app starts.',
            ),
          ),
          value: settings.defaultElectricianCalculation,
          items: [
            for (final calculation in ElectricianCalculation.values)
              DropdownMenuItem<ElectricianCalculation>(
                value: calculation,
                child: Text(
                  parent._getElectricianCalculationCategoryName(calculation),
                ),
              ),
          ],
          onChanged: (calculation) async {
            if (calculation == null ||
                calculation == settings.defaultElectricianCalculation) {
              return;
            }
            final saved = await parent._updateGlobalSettingsWith(
              (current) => current.copyWith(
                defaultElectricianCalculation: calculation,
              ),
            );
            if (!saved) return;
            onChanged();
            unawaited(
              parent.announceEvent(
                parent._s(
                  'Výchozí výpočet v režimu Elektro: ${parent._getElectricianCalculationCategoryName(calculation)}',
                  'Default Electrician mode calculation: ${parent._getElectricianCalculationCategoryName(calculation)}',
                ),
                category: SpeechCategory.settings,
                interruptCurrentSpeech: true,
              ),
            );
          },
        ),
        const Divider(),
        Semantics(header: true, child: Text(parent._l10n.screenReaderSection)),
        SegmentedButton<ScreenReaderMode>(
          segments: [
            ButtonSegment(
              value: ScreenReaderMode.auto,
              label: Text(parent._l10n.screenReaderAutoLabel),
            ),
            ButtonSegment(
              value: ScreenReaderMode.on,
              label: Text(parent._l10n.screenReaderOnLabel),
            ),
            ButtonSegment(
              value: ScreenReaderMode.off,
              label: Text(parent._l10n.screenReaderOffLabel),
            ),
          ],
          selected: {settings.screenReaderMode},
          showSelectedIcon: false,
          onSelectionChanged: (selected) => _update(
            (s) => s.copyWith(screenReaderMode: selected.first),
            parent._s(
              'Režim čtečky: ${_screenReaderModeName(selected.first)}',
              'Screen reader mode: ${_screenReaderModeName(selected.first)}',
            ),
          ),
        ),
        const Divider(),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(parent._l10n.voiceOutputTitle),
          value: settings.ttsEnabled,
          onChanged: (enabled) async {
            if (!enabled) {
              await parent.announceEvent(
                parent._l10n.voiceOff,
                category: SpeechCategory.settings,
                interruptCurrentSpeech: true,
              );
            }
            final saved = await parent._updateGlobalSettingsWith(
              (s) => s.copyWith(ttsEnabled: enabled),
            );
            if (!saved) return;
            onChanged();
            if (enabled) {
              unawaited(
                parent.announceEvent(
                  parent._l10n.voiceOn,
                  category: SpeechCategory.settings,
                  interruptCurrentSpeech: true,
                ),
              );
            }
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(parent._l10n.automaticIntermediateStepsTitle),
          subtitle: Text(parent._l10n.automaticIntermediateStepsDescription),
          value: settings.showIntermediateStepsAutomatically,
          onChanged: (enabled) => _update(
            (s) => s.copyWith(showIntermediateStepsAutomatically: enabled),
            parent._l10n.automaticIntermediateSteps(
              enabled
                  ? parent._s('Zapnuto', 'On')
                  : parent._s('Vypnuto', 'Off'),
            ),
          ),
        ),
        Semantics(
          button: true,
          label: parent._l10n.selectTtsEngine,
          child: OutlinedButton(
            onPressed: parent._showTtsEngineDialog,
            child: Text(
              '${parent._s('Engine', 'Engine')}: ${settings.ttsEngine ?? parent._s('Výchozí', 'Default')}',
            ),
          ),
        ),
        Semantics(
          button: true,
          label: parent._l10n.selectTtsVoice,
          child: OutlinedButton(
            onPressed: parent._showTtsVoiceDialog,
            child: Text(
              '${parent._s('Hlas', 'Voice')}: ${settings.ttsVoiceName ?? parent._s('Výchozí', 'Default')}',
            ),
          ),
        ),
        Semantics(
          button: true,
          label: parent._l10n.openSystemTtsSettings,
          child: OutlinedButton(
            onPressed: parent._openTtsSystemSettings,
            child: Text(parent._l10n.systemTtsSettingsButton),
          ),
        ),
        _stepper(
          context,
          label: parent._l10n.speechRate,
          value: settings.speechRate,
          decreaseLabel: parent._l10n.decreaseSpeechRate,
          increaseLabel: parent._l10n.increaseSpeechRate,
          onDelta: (delta) {
            final nv = (parent._globalSettings.speechRate + delta).clamp(
              0.1,
              1.0,
            );
            _update(
              (s) => s.copyWith(speechRate: nv),
              parent._l10n.speechRatePct((nv * 100).round()),
            );
          },
        ),
        _stepper(
          context,
          label: parent._l10n.volume,
          value: settings.speechVolume,
          decreaseLabel: parent._l10n.decreaseVolume,
          increaseLabel: parent._l10n.increaseVolume,
          onDelta: (delta) {
            final nv = (parent._globalSettings.speechVolume + delta).clamp(
              0.0,
              1.0,
            );
            _update(
              (s) => s.copyWith(speechVolume: nv),
              parent._l10n.volumePct((nv * 100).round()),
            );
          },
        ),
      ],
    );
  }
}

class _AdvancedFunctionsDialog extends StatefulWidget {
  final _CalculatorScreenState parent;
  const _AdvancedFunctionsDialog({required this.parent});

  @override
  State<_AdvancedFunctionsDialog> createState() =>
      _AdvancedFunctionsDialogState();
}

class _AdvancedFunctionsDialogState extends State<_AdvancedFunctionsDialog> {
  late _CalculatorScreenState parent;

  @override
  void initState() {
    super.initState();
    parent = widget.parent;
  }

  List<Widget> _buildSections(BuildContext ctx) {
    List<Widget> sections = [];
    if (parent._currentMode == CalculatorMode.statistics) {
      sections.add(
        _CollapsibleSection(
           title: parent._l10n.modeStatistics,
           onExpandedChanged: (title, expanded) =>
               parent._announceCollapsibleSectionToggle(title, expanded),
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => parent._showStatisticsHelpDialog(),
                    icon: const Icon(Icons.help_outline, size: 18),
                    label: Text(parent._l10n.statsHelpButton),
                  ),
                  const SizedBox(height: 8),
                  if (parent._hasStatsSet)
                    Semantics(
                      label: parent._l10n.statsCurrentSetLabel(
                        parent._statsSets[parent._currentStatsSetIndex].name,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(8.0),
                        color: Colors.blue.withOpacity(0.1),
                        child: Column(
                          children: [
                            Text(
                              parent._l10n.statsCurrentSetLabel(
                                    parent
                                        ._statsSets[parent
                                            ._currentStatsSetIndex]
                                        .name,
                                  ) +
                                  ' (${parent._statsMemory.length} ${parent._getStatsCountForm(parent._statsMemory.length)})',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            if (parent._currentFieldCount > 1)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: StatefulBuilder(
                                  builder: (ctx, setLocalState) {
                                    final fieldNames = parent
                                        ._statsSets[parent
                                            ._currentStatsSetIndex]
                                        .fieldNames;
                                    return InkWell(
                                      onTap: () {
                                        final nextIndex =
                                            (parent._selectedFieldIndex + 1) %
                                            parent._currentFieldCount;
                                        parent.setState(
                                          () => parent._selectedFieldIndex =
                                              nextIndex,
                                        );
                                        setLocalState(() {});
                                        parent.speak(
                                          parent._s(
                                            'Vybráno pole ${fieldNames[nextIndex]}',
                                            'Selected field ${fieldNames[nextIndex]}',
                                          ),
                                        );
                                      },
                                      child: Semantics(
                                        liveRegion: true,
                                        label: parent._s(
                                          'Pole: ${fieldNames[parent._selectedFieldIndex]}',
                                          'Field: ${fieldNames[parent._selectedFieldIndex]}',
                                        ),
                                        excludeSemantics: true,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 8,
                                            horizontal: 4,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                parent._s('Pole: ', 'Field: '),
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                fieldNames[parent
                                                    ._selectedFieldIndex],
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Icon(Icons.swap_horiz, size: 14),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Text(
                        parent._s(
                          'Není vytvořena žádná sada. Vytvořte novou sadu tlačítkem SETS na hlavní klávesnici.',
                          'No set created. Create a new set using the SETS button on the main keyboard.',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontStyle: FontStyle.italic),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 4,
                    runSpacing: 4,
                    children:
                        [
                          'MEAN',
                          'SD',
                          'VAR',
                          'SUM',
                          'MED',
                          'MODE',
                          'CV',
                          'WMEAN',
                          'WVAR',
                          'WSD',
                          'WCV',
                          'MIN',
                          'MAX',
                        ].map((b) {
                          return LayoutBuilder(
                            builder: (lbCtx, lbConstraints) {
                              final lbWidth = lbConstraints.maxWidth.isFinite
                                  ? lbConstraints.maxWidth
                                  : MediaQuery.of(lbCtx).size.width * 0.85;
                              final lbScale = parent._responsiveScale(lbCtx);
                              return SizedBox(
                                width: (lbWidth - 12) / 4,
                                height: 50 * lbScale,
                                child: parent.buildButton(
                                  b,
                                  onPressed: () async {
                                    await parent._handleButtonPressed(b);
                                  },
                                  expanded: false,
                                ),
                              );
                            },
                          );
                        }).toList(),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () async {
                      if (parent._lastAddedBatch.isEmpty) {
                        parent.speak(
                          parent._s(
                            'Žádná data v poslední dávce.',
                            'No data in the last batch.',
                          ),
                          force: true,
                        );
                      } else {
                        String valuesStr = parent._lastAddedBatch
                            .map(
                              (r) => r.values
                                  .map(
                                    (v) => parent
                                        ._formatNumber(v)
                                        .replaceAll('.', ','),
                                  )
                                  .join(';'),
                            )
                            .join(' ');
                        parent.speak(
                          parent._s(
                            'Poslední vložená data: $valuesStr',
                            'Last added data: $valuesStr',
                          ),
                          force: true,
                        );
                      }
                    },
                    child: Text(
                      parent._s(
                        'Přečíst naposledy vložená data',
                        'Read last added data',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (parent._currentMode == CalculatorMode.unitConversion) {
      sections.add(
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: parent._selectedUnitCategory,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: parent._s('Kategorie', 'Category'),
                    ),
                    items: parent._unitCategories.keys
                        .map(
                          (cat) => DropdownMenuItem(
                            value: cat,
                            child: Text(
                              parent._getCategorySpeech(cat),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val == null) return;
                      // Sdílená logika s panelem na hlavní obrazovce.
                      parent._selectUnitCategory(val);
                      setState(() {});
                    },
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          label: parent._s(
                            'Převod z jednotky',
                            'Convert from unit',
                          ),
                          child: DropdownButtonFormField<String>(
                            initialValue: parent._unitFrom,
                            isExpanded: true,
                            isDense: true,
                            decoration: InputDecoration(
                              labelText: parent._s('Z', 'From'),
                            ),
                            items: parent
                                ._unitCategories[parent._selectedUnitCategory]!
                                .keys
                                .map(
                                  (u) => DropdownMenuItem(
                                    value: u,
                                    child: Text(
                                      parent._getUnitSpeech(u),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val == null) return;
                              // ignore: invalid_use_of_protected_member
                              parent.setState(() => parent._unitFrom = val);
                              parent.speak(
                                parent._s(
                                  'Z jednotky ${parent._getUnitSpeech(val)}',
                                  'From unit ${parent._getUnitSpeech(val)}',
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const Icon(Icons.arrow_forward),
                      Expanded(
                        child: Semantics(
                          label: parent._s(
                            'Převod na jednotku',
                            'Convert to unit',
                          ),
                          child: DropdownButtonFormField<String>(
                            initialValue: parent._unitTo,
                            isExpanded: true,
                            isDense: true,
                            decoration: InputDecoration(
                              labelText: parent._s('Na', 'To'),
                            ),
                            items: parent
                                ._unitCategories[parent._selectedUnitCategory]!
                                .keys
                                .map(
                                  (u) => DropdownMenuItem(
                                    value: u,
                                    child: Text(
                                      parent._getUnitSpeech(u),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val == null) return;
                              // ignore: invalid_use_of_protected_member
                              parent.setState(() => parent._unitTo = val);
                              parent.speak(
                                parent._s(
                                  'Na jednotku ${parent._getUnitSpeech(val)}',
                                  'To unit ${parent._getUnitSpeech(val)}',
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: parent._convertUnits,
                      icon: const Icon(Icons.sync),
                      label: Text(parent._l10n.convertButton),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (parent._currentMode == CalculatorMode.time) {
      sections.add(
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    parent._l10n.timeHelp,
                    style: const TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  StatefulBuilder(
                    builder: (ctx, setLocalState) {
                      return SwitchListTile(
                        title: Text(parent._l10n.timeDecimalMinutes),
                        value: parent._timeDecimalMinutesEnabled,
                        onChanged: (val) {
                          parent.setState(() {
                            parent._timeDecimalMinutesEnabled = val;
                          });
                          setLocalState(() {});
                          final msg = val
                              ? parent._l10n.timeDecimalMinutesOn
                              : parent._l10n.timeDecimalMinutesOff;
                          unawaited(
                            parent.announceEvent(
                              msg,
                              category: SpeechCategory.actionConfirm,
                              interruptCurrentSpeech: true,
                            ),
                          );
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      LayoutBuilder(
                        builder: (lbCtx, lbC) {
                          final w = lbC.maxWidth.isFinite
                              ? lbC.maxWidth
                              : MediaQuery.of(lbCtx).size.width * 0.85;
                          final s = parent._responsiveScale(lbCtx);
                          return SizedBox(
                            width: (w - 4) / 2,
                            height: 50 * s,
                            child: parent.buildButton(
                              'NOW',
                              semanticLabel: parent._l10n.timeNowHint,
                              onPressed: () async =>
                                  parent._insertCurrentTime(),
                              expanded: false,
                            ),
                          );
                        },
                      ),
                      LayoutBuilder(
                        builder: (lbCtx, lbC) {
                          final w = lbC.maxWidth.isFinite
                              ? lbC.maxWidth
                              : MediaQuery.of(lbCtx).size.width * 0.85;
                          final s = parent._responsiveScale(lbCtx);
                          return SizedBox(
                            width: (w - 4) / 2,
                            height: 50 * s,
                            child: parent.buildButton(
                              'DIFF',
                              semanticLabel: parent._l10n.timeDiffHint,
                              onPressed: () async =>
                                  await parent._handleButtonPressed('DIFF'),
                              expanded: false,
                            ),
                          );
                        },
                      ),
                      LayoutBuilder(
                        builder: (lbCtx, lbC) {
                          final w = lbC.maxWidth.isFinite
                              ? lbC.maxWidth
                              : MediaQuery.of(lbCtx).size.width * 0.85;
                          final s = parent._responsiveScale(lbCtx);
                          return SizedBox(
                            width: (w - 4) / 2,
                            height: 50 * s,
                            child: parent.buildButton(
                              'TO_SEC',
                              semanticLabel: parent._l10n.timeToSec,
                              onPressed: () async =>
                                  await parent._handleButtonPressed('TO_SEC'),
                              expanded: false,
                            ),
                          );
                        },
                      ),
                      LayoutBuilder(
                        builder: (lbCtx, lbC) {
                          final w = lbC.maxWidth.isFinite
                              ? lbC.maxWidth
                              : MediaQuery.of(lbCtx).size.width * 0.85;
                          final s = parent._responsiveScale(lbCtx);
                          return SizedBox(
                            width: (w - 4) / 2,
                            height: 50 * s,
                            child: parent.buildButton(
                              'TO_HMS',
                              semanticLabel: parent._l10n.timeToHms,
                              onPressed: () async =>
                                  await parent._handleButtonPressed('TO_HMS'),
                              expanded: false,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (parent._currentMode == CalculatorMode.currency) {
      sections.add(
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        // Bez vnějšího Semantics: labelText níže je jediný
                        // popisek (vnější identický label by se četl 2×).
                        child: DropdownButtonFormField<String>(
                          initialValue: parent._currencyFrom,
                          isExpanded: true,
                          isDense: true,
                          decoration: InputDecoration(
                            labelText: parent._l10n.currencyFromLabel,
                          ),
                          items: parent._currencyRates.keys
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(
                                    parent._currencyDisplayName(c),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            parent.setState(() => parent._currencyFrom = v);
                            parent._saveCurrencyRates();
                            unawaited(
                              parent.announceEvent(
                                parent._s(
                                  'Z měny ${parent._currencyDisplayName(v)}',
                                  'From ${parent._currencyDisplayName(v)}',
                                ),
                                category: SpeechCategory.actionConfirm,
                              ),
                            );
                            setState(() {});
                          },
                        ),
                      ),
                      const Icon(Icons.arrow_forward),
                      Expanded(
                        // Bez vnějšího Semantics: labelText níže je jediný
                        // popisek (vnější identický label by se četl 2×).
                        child: DropdownButtonFormField<String>(
                          initialValue: parent._currencyTo,
                          isExpanded: true,
                          isDense: true,
                          decoration: InputDecoration(
                            labelText: parent._l10n.currencyToLabel,
                          ),
                          items: parent._currencyRates.keys
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(
                                    parent._currencyDisplayName(c),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            parent.setState(() => parent._currencyTo = v);
                            parent._saveCurrencyRates();
                            unawaited(
                              parent.announceEvent(
                                parent._s(
                                  'Na měnu ${parent._currencyDisplayName(v)}',
                                  'To ${parent._currencyDisplayName(v)}',
                                ),
                                category: SpeechCategory.actionConfirm,
                              ),
                            );
                            setState(() {});
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      parent._currencyLastUpdate == null
                          ? parent._s(
                              'Kurzy dosud neaktualizovány',
                              'Rates not yet updated',
                            )
                          : parent._l10n.currencyLastUpdate(
                              parent._formatCurrencyDate(
                                parent._currencyLastUpdate,
                              ),
                            ),
                      style: const TextStyle(
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: parent._convertCurrency,
                      icon: const Icon(Icons.sync),
                      label: Text(parent._l10n.convertButton),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: parent._currencyLoading
                              ? null
                              : () async {
                                  await parent._updateCurrencyRatesOnline(
                                    silent: false,
                                  );
                                  setState(() {});
                                },
                          icon: parent._currencyLoading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.refresh, size: 18),
                          label: Text(parent._l10n.currencyUpdateButton),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              parent._showCurrencyManagerDialog(),
                          icon: const Icon(Icons.settings, size: 18),
                          label: Text(
                            parent._l10n.currencyManageButton,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (parent._currencyLoading)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          parent._l10n.currencyUpdating,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (parent._currentMode == CalculatorMode.scientific) {
      sections.add(
        _CollapsibleSection(
           title: parent._s('Rychlý přístup', 'Quick access'),
           onExpandedChanged: (title, expanded) =>
               parent._announceCollapsibleSectionToggle(title, expanded),
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Semantics(
                container: true,
                label: parent._s(
                  'Vyberte funkce, které se zobrazí v rychlém přístupu.',
                  'Choose functions shown in quick access.',
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      parent._s(
                        'Jak na to: 1. klepněte na Začít od nuly, 2. vyberte oblíbené funkce, 3. výběr se automaticky uloží. Potom je najdete pod tlačítkem Rychlé na obou stránkách vědeckého režimu.',
                        'How to: 1. tap Start from scratch, 2. choose your favourite functions, 3. the selection is saved automatically. Then open them with the Quick button on either scientific page.',
                      ),
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.restart_alt, size: 18),
                      label: Text(
                        parent._s('Začít od nuly', 'Start from scratch'),
                      ),
                      onPressed: parent._quickAccessFunctions.isEmpty
                          ? null
                          : () async {
                              parent.setState(
                                () => parent._quickAccessFunctions.clear(),
                              );
                              await parent._saveQuickAccessFunctions();
                              setState(() {});
                              await parent.announceEvent(
                                parent._s(
                                  'Rychlý přístup vymazán. Nyní vyberte funkce, které chcete přidat.',
                                  'Quick access cleared. Now choose the functions you want to add.',
                                ),
                                category: SpeechCategory.actionConfirm,
                                interruptCurrentSpeech: true,
                              );
                            },
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: _CalculatorScreenState._quickAccessCandidates.map((
                        label,
                      ) {
                        final selected = parent._quickAccessFunctions.contains(
                          label,
                        );
                        final functionName = parent._getButtonName(label);
                        return FilterChip(
                          label: Text(label, semanticsLabel: functionName),
                          selected: selected,
                          onSelected: (value) async {
                            parent.setState(() {
                              if (value) {
                                parent._quickAccessFunctions.add(label);
                              } else {
                                parent._quickAccessFunctions.remove(label);
                              }
                            });
                            await parent._saveQuickAccessFunctions();
                            setState(() {});
                            await parent.announceEvent(
                              parent._s(
                                value
                                    ? 'Přidáno do rychlého přístupu: $functionName.'
                                    : 'Odebráno z rychlého přístupu: $functionName.',
                                value
                                    ? 'Added to quick access: $functionName.'
                                    : 'Removed from quick access: $functionName.',
                              ),
                              category: SpeechCategory.actionConfirm,
                              interruptCurrentSpeech: true,
                            );
                          },
                        );
                      }).toList(),
                    ),
                    if (parent._quickAccessFunctions.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        parent._s(
                          'Vybrané funkce a jejich pořadí',
                          'Selected functions and their order',
                        ),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      ...parent._quickAccessFunctions.asMap().entries.map((
                        entry,
                      ) {
                        final index = entry.key;
                        final label = entry.value;
                        final first = index == 0;
                        final last =
                            index == parent._quickAccessFunctions.length - 1;
                        final position = parent._s(
                          '${index + 1} z ${parent._quickAccessFunctions.length}',
                          '${index + 1} of ${parent._quickAccessFunctions.length}',
                        );

                        Future<void> announceAndSave(String message) async {
                          await parent._saveQuickAccessFunctions();
                          if (mounted) setState(() {});
                          await parent.announceEvent(
                            message,
                            category: SpeechCategory.actionConfirm,
                            interruptCurrentSpeech: true,
                          );
                        }

                        Future<void> move(int offset) async {
                          final newIndex = index + offset;
                          if (newIndex < 0 ||
                              newIndex >= parent._quickAccessFunctions.length) {
                            return;
                          }
                          parent.setState(() {
                            final item = parent._quickAccessFunctions.removeAt(
                              index,
                            );
                            parent._quickAccessFunctions.insert(newIndex, item);
                          });
                          final functionName = parent._getButtonName(label);
                          final movedUp = offset < 0;
                          await announceAndSave(
                            parent._s(
                              movedUp
                                  ? '$functionName přesunuto nahoru na pozici ${newIndex + 1} z ${parent._quickAccessFunctions.length}'
                                  : '$functionName přesunuto dolů na pozici ${newIndex + 1} z ${parent._quickAccessFunctions.length}',
                              movedUp
                                  ? '$functionName moved up to position ${newIndex + 1} of ${parent._quickAccessFunctions.length}'
                                  : '$functionName moved down to position ${newIndex + 1} of ${parent._quickAccessFunctions.length}',
                            ),
                          );
                        }

                        return KeyedSubtree(
                          key: ValueKey('quick_access_$label'),
                          child: Semantics(
                            container: true,
                            explicitChildNodes: true,
                             label: parent._s(
                               '${parent._getButtonName(label)}, pozice $position',
                               '${parent._getButtonName(label)}, position $position',
                             ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(parent._getButtonName(label)),
                                ),
                                IconButton(
                                  tooltip: parent._s(
                                    'Posunout výše',
                                    'Move up',
                                  ),
                                  onPressed: first ? null : () => move(-1),
                                  icon: const Icon(Icons.arrow_upward),
                                ),
                                IconButton(
                                  tooltip: parent._s(
                                    'Posunout níže',
                                    'Move down',
                                  ),
                                  onPressed: last ? null : () => move(1),
                                  icon: const Icon(Icons.arrow_downward),
                                ),
                                IconButton(
                                  tooltip: parent._s('Odebrat', 'Remove'),
                                  onPressed: () async {
                                    parent.setState(
                                      () => parent._quickAccessFunctions
                                          .removeAt(index),
                                    );
                                     await announceAndSave(
                                       parent._s(
                                         '${parent._getButtonName(label)} odebráno z rychlého přístupu',
                                         '${parent._getButtonName(label)} removed from quick access',
                                       ),
                                     );
                                  },
                                  icon: const Icon(Icons.remove_circle_outline),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                    if (parent._quickAccessFunctions.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          parent._s(
                            'Rychlý přístup je prázdný. Vyberte alespoň jednu funkci.',
                            'Quick access is empty. Choose at least one function.',
                          ),
                          style: const TextStyle(fontStyle: FontStyle.italic),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
      sections.add(
        _CollapsibleSection(
           title: parent._l10n.sectionTrigonometry,
           onExpandedChanged: (title, expanded) =>
               parent._announceCollapsibleSectionToggle(title, expanded),
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 4,
                runSpacing: 4,
                children: ['SIN', 'COS', 'TAN', 'ASIN', 'ACOS', 'ATAN'].map((
                  b,
                ) {
                  return LayoutBuilder(
                    builder: (lbCtx, lbConstraints) {
                      final lbWidth = lbConstraints.maxWidth.isFinite
                          ? lbConstraints.maxWidth
                          : MediaQuery.of(lbCtx).size.width * 0.85;
                      final lbScale = parent._responsiveScale(lbCtx);
                      return SizedBox(
                        width: (lbWidth - 12) / 4,
                        height: 50 * lbScale,
                        child: parent.buildButton(b, expanded: false),
                      );
                    },
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      );
    }

    sections.add(
      _CollapsibleSection(
         title: parent._l10n.sectionFunctions,
         onExpandedChanged: (title, expanded) =>
             parent._announceCollapsibleSectionToggle(title, expanded),
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 4,
              runSpacing: 4,
              children:
                  [
                    '√',
                    '∛',
                    'ⁿ√',
                    '!',
                    'LOG',
                    'LN',
                    'EXP',
                    'x²',
                    'x³',
                    '^',
                    '\u03C0',
                    'e',
                    'DMS',
                    '°→\'',
                    '\'→°',
                    '°→RAD',
                    'RAD→°',
                    'ANS',
                    'ABS',
                    'PCT',
                  ].map((b) {
                    return LayoutBuilder(
                      builder: (lbCtx, lbConstraints) {
                        final lbWidth = lbConstraints.maxWidth.isFinite
                            ? lbConstraints.maxWidth
                            : MediaQuery.of(lbCtx).size.width * 0.85;
                        final lbScale = parent._responsiveScale(lbCtx);
                        return SizedBox(
                          width: (lbWidth - 12) / 4,
                          height: 50 * lbScale,
                          child: parent.buildButton(b, expanded: false),
                        );
                      },
                    );
                  }).toList(),
            ),
          ),
        ],
      ),
    );

    sections.add(
      _CollapsibleSection(
         title: parent._s('Paměť', 'Memory'),
         onExpandedChanged: (title, expanded) =>
             parent._announceCollapsibleSectionToggle(title, expanded),
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 4,
                  runSpacing: 4,
                  children: ['STO', 'RCL', 'CLR'].map((b) {
                    return LayoutBuilder(
                      builder: (lbCtx, lbConstraints) {
                        final lbWidth = lbConstraints.maxWidth.isFinite
                            ? lbConstraints.maxWidth
                            : MediaQuery.of(lbCtx).size.width * 0.85;
                        final lbScale = parent._responsiveScale(lbCtx);
                        return SizedBox(
                          width: (lbWidth - 8) / 3.2,
                          height: 50 * lbScale,
                          child: parent.buildButton(b, expanded: false),
                        );
                      },
                    );
                  }).toList(),
                ),
                const Divider(),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 4,
                  runSpacing: 4,
                  children:
                      _CalculatorScreenState.kMemoryVariables.map((b) {
                    return LayoutBuilder(
                      builder: (lbCtx, lbConstraints) {
                        final lbWidth = lbConstraints.maxWidth.isFinite
                            ? lbConstraints.maxWidth
                            : MediaQuery.of(lbCtx).size.width * 0.85;
                        final lbScale = parent._responsiveScale(lbCtx);
                        return SizedBox(
                          width: (lbWidth - 12) / 4,
                          height: 50 * lbScale,
                          child: parent.buildButton(
                            b,
                            semanticLabel: parent._s(
                              'Proměnná $b',
                              'Variable $b',
                            ),
                            onPressed: () => parent._handleMemoryVariable(b),
                            expanded: false,
                          ),
                        );
                      },
                    );
                  }).toList(),
                ),
                const Divider(),
                Semantics(
                  label: parent._s(
                    'Vymazat všechny proměnné paměti, zobrazí potvrzovací dialog',
                    'Clear all memory variables, shows confirmation dialog',
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.delete_forever, size: 18),
                      label: Text(
                        parent._s(
                          'Vymazat všechny proměnné',
                          'Clear all variables',
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.all(12),
                      ),
                      onPressed: () => parent._showClearMemoryConfirmation(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    sections.add(
      _CollapsibleSection(
         title: parent._s('Periodická čísla', 'Repeating decimals'),
         onExpandedChanged: (title, expanded) =>
             parent._announceCollapsibleSectionToggle(title, expanded),
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    LayoutBuilder(
                      builder: (lbCtx, lbConstraints) {
                        final lbWidth = lbConstraints.maxWidth.isFinite
                            ? lbConstraints.maxWidth
                            : MediaQuery.of(lbCtx).size.width * 0.85;
                        final lbScale = parent._responsiveScale(lbCtx);
                        final hasPeriod = RegExp(r'\(\d+\)$').hasMatch(
                          parent.display.isEmpty && parent._hasResult
                              ? parent._lastResult
                              : parent.display,
                        );
                        final toggleLabel = parent._s(
                          'Přepnout periodu, krátký stisk posune periodu o číslici vlevo, při celé desetinné části ji odstraní. Klávesová zkratka Ctrl+Shift+P',
                          'Toggle period, tap moves period one digit left, removes it when whole fraction is repeating. Shortcut Ctrl+Shift+P',
                        );
                        return SizedBox(
                          width: (lbWidth - 4) / 2,
                          height: 50 * lbScale,
                          child: parent.buildButton(
                            '…',
                            semanticLabel: toggleLabel,
                            color: hasPeriod ? Colors.green : null,
                            onPressed: () {
                              Navigator.pop(lbCtx);
                              Future.delayed(
                                const Duration(milliseconds: 170),
                                () => parent._togglePeriod(),
                              );
                            },
                            expanded: false,
                          ),
                        );
                      },
                    ),
                    LayoutBuilder(
                      builder: (lbCtx, lbConstraints) {
                        final lbWidth = lbConstraints.maxWidth.isFinite
                            ? lbConstraints.maxWidth
                            : MediaQuery.of(lbCtx).size.width * 0.85;
                        final lbScale = parent._responsiveScale(lbCtx);
                        return SizedBox(
                          width: (lbWidth - 4) / 2,
                          height: 50 * lbScale,
                          child: parent.buildButton(
                            parent._s('UPRAVIT', 'EDIT'),
                            semanticLabel: parent._s(
                              'Ruční úprava periody, otevře dialog s neperiodickou částí a periodou 1 až 9 číslic',
                              'Edit period manually, opens dialog with non-repeating part and period 1 to 9 digits',
                            ),
                            onPressed: () {
                              Navigator.pop(lbCtx);
                              Future.delayed(
                                const Duration(milliseconds: 170),
                                () => parent._showPeriodEditDialog(),
                              );
                            },
                            expanded: false,
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  parent._s(
                    'Funguje pro číslo před kurzorem nebo poslední výsledek, vyžaduje desetinnou část. Dlouhý stisk … na hlavní klávesnici dělá totéž.',
                    'Works for number before cursor or last result, requires decimal part. Long press … on main keyboard does the same.',
                  ),
                  style: const TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );

    sections.add(
      _CollapsibleSection(
         title: parent._s('Zobrazení', 'Display'),
         onExpandedChanged: (title, expanded) =>
             parent._announceCollapsibleSectionToggle(title, expanded),
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 4,
              runSpacing: 4,
              children: [
                SizedBox(
                  width: 80 * parent._responsiveScale(ctx),
                  height: 50 * parent._responsiveScale(ctx),
                  child: parent.buildButton(
                    'NORM',
                    semanticLabel: parent._s(
                      'Standardní zobrazení',
                      'Standard display',
                    ),
                    onPressed: () {
                      // ignore: invalid_use_of_protected_member
                       parent.setState(
                         () => parent._displayFormat = DisplayFormat.standard,
                       );
                       if (parent.mounted) {
                         parent._showAccessibleSnackBar(
                           parent._s(
                             'Nastaveno standardní zobrazení',
                             'Standard display set',
                           ),
                           scaffoldContext: ctx,
                         );
                       }
                    },
                    expanded: false,
                  ),
                ),
                SizedBox(
                  width: 80 * parent._responsiveScale(ctx),
                  height: 50 * parent._responsiveScale(ctx),
                  child: parent.buildButton(
                    'FIX',
                    semanticLabel: parent._s(
                      'Zobrazení s pevným počtem desetinných míst',
                      'Fixed decimal places display',
                    ),
                    onPressed: () =>
                        parent._showPrecisionDialog(DisplayFormat.fix),
                    expanded: false,
                  ),
                ),
                SizedBox(
                  width: 80 * parent._responsiveScale(ctx),
                  height: 50 * parent._responsiveScale(ctx),
                  child: parent.buildButton(
                    'SCI',
                    semanticLabel: parent._s(
                      'Vědecký zápis',
                      'Scientific notation',
                    ),
                    onPressed: () =>
                        parent._showPrecisionDialog(DisplayFormat.sci),
                    expanded: false,
                  ),
                ),
                SizedBox(
                  width: 80 * parent._responsiveScale(ctx),
                  height: 50 * parent._responsiveScale(ctx),
                  child: parent.buildButton(
                    'ENG',
                    semanticLabel: parent._s(
                      'Inženýrský zápis',
                      'Engineering notation',
                    ),
                    onPressed: () =>
                        parent._showPrecisionDialog(DisplayFormat.eng),
                    expanded: false,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return sections;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding: parent._dialogInsetPadding(),
      semanticLabel: parent._s('Pokročilé funkce', 'Advanced functions'),
      title: Semantics(
        header: true,
        child: Text(parent._s('Pokročilé funkce', 'Advanced functions')),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: _buildSections(context),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },
          child: Text(parent._s('ZAVŘÍT', 'CLOSE')),
        ),
      ],
    );
  }
}

/// Rychlý paměťový dialog: Paměť → A.
///
/// Hlavní cesta ukládá okamžitě bez mezikroku „Uložit": mřížka
/// A,B,C,D,E,F,X,Y,M volá sdílený [parent.storeCurrentValueToMemory].
/// Sekundární akce: vyvolání (stejný dialog, druhý krok přes
/// [parent.recallMemoryVariable]), přehled hodnot přímo z [parent._memory]
/// a vymazání přes existující [parent._showClearMemoryConfirmation].
/// Klávesnice 4×7 ani Advanced Functions sekce se nemění.
class _QuickMemoryDialog extends StatefulWidget {
  final _CalculatorScreenState parent;
  const _QuickMemoryDialog({required this.parent});

  @override
  State<_QuickMemoryDialog> createState() => _QuickMemoryDialogState();
}

class _QuickMemoryDialogState extends State<_QuickMemoryDialog> {
  static const List<String> _variables = _CalculatorScreenState.kMemoryVariables;

  /// Režim rychlého dialogu. Výchozí je vložení symbolu — samotné otevření
  /// dialogu nesmí implicitně znamenat „uložit hodnotu".
  _QuickMemAction _action = _QuickMemAction.insert;
  bool _showOverview = false;
  bool _showDeleteSingle = false;
  String? _deleteSingleSelected;

  @override
  void initState() {
    super.initState();
    // Vstupní kontext dialogu (titul + instrukce + aktuální režim) se ohlašuje
    // právě jednou, vždy přes centrální announceEvent — ten sám zvolí kanál
    // podle režimu čtečky (aktivní → přístupnostní kanál, neaktivní → vlastní
    // TTS, UNKNOWN/auto → ticho). Žádný paralelní speak(), žádné přímé
    // SemanticsService volání. Post-frame + mounted: zpráva odejde až po
    // připojení dialogu a nikdy po jeho zániku.
    final parent = widget.parent;
    final message =
        '${parent._l10n.sectionMemory}. '
        '${parent._s('Vyberte operaci s pamětí. Samotné otevření dialogu nic nemění.', 'Choose a memory operation. Opening the dialog changes nothing.')} '
        '${switch (_action) {
          _QuickMemAction.insert => parent._l10n.quickMemoryInsertTitle,
          _QuickMemAction.store => parent._l10n.quickMemorySaveTo,
          _QuickMemAction.recall => parent._l10n.quickMemoryRecallTitle,
        }}';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      parent.announceEvent(message, category: SpeechCategory.actionConfirm);
    });
  }

  Widget _variableGrid(
    BuildContext ctx, {
    required String Function(String) semanticLabelFor,
    required void Function(String) onSelect,
  }) {
    final parent = widget.parent;
    // Žádný LayoutBuilder: scrollable AlertDialog měří content intrinsicky
    // (Wrap → dry layout), což _RenderLayoutBuilder nepodporuje a padá.
    // Šířka se odvozuje z MediaQuery, výška je fixní × responsive scale.
    final dialogWidth = MediaQuery.of(ctx).size.width.clamp(280.0, 420.0);
    final cellWidth = (dialogWidth - 100) / 3;
    final cellHeight = 50 * parent._responsiveScale(ctx);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 4,
      runSpacing: 4,
      children: _variables.map((b) {
        return SizedBox(
          width: cellWidth,
          height: cellHeight,
          child: parent.buildButton(
            b,
            semanticLabel: semanticLabelFor(b),
            onPressed: () => onSelect(b),
            expanded: false,
          ),
        );
      }).toList(),
    );
  }

  Widget _secondaryActions(BuildContext ctx) {
    final parent = widget.parent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        ElevatedButton.icon(
          icon: const Icon(Icons.list_alt, size: 18),
          label: Text(parent._l10n.memoryOverviewAction),
          onPressed: () => setState(() {
            _showOverview = true;
          }),
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          icon: const Icon(Icons.delete, size: 18),
          label: Text(parent._l10n.memoryDeleteSingleAction),
          onPressed: () {
            final occupied = parent._occupiedMemoryVariableNames();
            if (occupied.isEmpty) {
              return;
            }
            setState(() {
              _showDeleteSingle = true;
              _showOverview = false;
              _deleteSingleSelected = null;
            });
          },
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          icon: const Icon(Icons.delete_forever, size: 18),
          label: Text(parent._l10n.memoryClearAction),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.redAccent,
            foregroundColor: Colors.white,
          ),
          onPressed: () => parent._showClearMemoryConfirmation(),
        ),
      ],
    );
  }

  Widget _overviewList() {
    final parent = widget.parent;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            parent._l10n.memoryOverviewTitle,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 8),
        ..._variables.map((k) {
          final raw = parent._memory[k] ?? 0;
          final vis = parent._formatNumberSmart(raw).replaceAll('.', ',');
          return Semantics(
            label: '${parent._l10n.variableName(k)}: $vis',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 32,
                    child: Text(
                      k,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  Expanded(child: Text('= $vis')),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => setState(() => _showOverview = false),
          child: Text(parent._s('ZPĚT', 'BACK')),
        ),
      ],
    );
  }

  /// Seznam pouze obsazených proměnných pro výběr konkrétní k smazání.
  /// Každá položka zobrazuje název a aktuální hodnotu.
  Widget _deleteSingleList() {
    final parent = widget.parent;
    final occupied = parent._occupiedMemoryVariableNames();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            parent._l10n.memoryDeleteSingleTitle(
              parent._s('Proměnná', 'Variable'),
            ),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 8),
        if (occupied.isEmpty)
          Text(
            parent._l10n.memoryAlreadyEmpty,
            style: const TextStyle(fontStyle: FontStyle.italic),
          )
        else
          ...occupied.map((k) {
            final raw = parent._memory[k] ?? 0;
            final vis = parent._formatNumberSmart(raw).replaceAll('.', ',');
            final isSelected = _deleteSingleSelected == k;
            return Semantics(
              label: '${parent._l10n.variableName(k)}: $vis',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: ElevatedButton.icon(
                  icon: Icon(
                    isSelected ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    size: 18,
                    color: isSelected ? Colors.redAccent : null,
                  ),
                  label: Text('$k = $vis'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isSelected
                        ? Colors.redAccent.withOpacity(0.15)
                        : null,
                    foregroundColor: isSelected ? Colors.redAccent : null,
                    alignment: Alignment.centerLeft,
                  ),
                  onPressed: () {
                    setState(() {
                      _deleteSingleSelected = k;
                    });
                    parent._showDeleteSingleMemoryConfirmation(k);
                  },
                ),
              ),
            );
          }).toList(),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => setState(() {
            _showDeleteSingle = false;
            _deleteSingleSelected = null;
          }),
          child: Text(parent._s('ZPĚT', 'BACK')),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final parent = widget.parent;
    // Stejná struktura jako _AdvancedFunctionsDialog: nescrollovatelný
    // AlertDialog + ListView. Scrollable AlertDialog by měřil content
    // intrinsicky a buildButton (uvnitř LayoutBuilder) na dry layout padá.
    final List<Widget> content;
    if (_showOverview) {
      content = [_overviewList()];
    } else if (_showDeleteSingle) {
      content = [_deleteSingleList()];
    } else {
      content = [
        Text(
          parent._s(
            'Vyberte operaci s pamětí. Samotné otevření dialogu nic nemění.',
            'Choose a memory operation. Opening the dialog changes nothing.',
          ),
        ),
        const SizedBox(height: 8),
        _modeSwitch(parent),
        const SizedBox(height: 8),
        _modeContent(context, parent),
        _secondaryActions(context),
      ];
    }
    return AlertDialog(
      insetPadding: parent._dialogInsetPadding(),
      semanticLabel: parent._l10n.sectionMemory,
      title: Semantics(header: true, child: Text(parent._l10n.sectionMemory)),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(shrinkWrap: true, children: content),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(parent._s('ZAVŘÍT', 'CLOSE')),
        ),
      ],
    );
  }

  /// Výběr právě jednoho ze tří režimů standardním `SegmentedButton`
  /// (stejný vzor jako přepínače v Quick Setup / nastavení přístupnosti).
  /// Vybraný režim nese v Semantics `selected` (nikoli `disabled`), takže
  /// čtečka oznámí stav i pořadí. Výběr pouze přepíná obsah dialogu —
  /// nikdy sám neukládá, nevyvolává ani nevkládá. Výchozí je vložení symbolu.
  Widget _modeSwitch(_CalculatorScreenState parent) {
    return SegmentedButton<_QuickMemAction>(
      segments: [
        ButtonSegment(
          value: _QuickMemAction.insert,
          label: Text(parent._l10n.memoryInsertAction),
        ),
        ButtonSegment(
          value: _QuickMemAction.store,
          label: Text(parent._l10n.memoryStoreAction),
        ),
        ButtonSegment(
          value: _QuickMemAction.recall,
          label: Text(parent._l10n.memoryRecallAction),
        ),
      ],
      selected: {_action},
      showSelectedIcon: false,
      onSelectionChanged: (sel) {
        if (sel.isEmpty) return;
        final next = sel.first;
        // Opakovaný tap aktivního segmentu: žádná změna, žádné oznámení.
        if (next == _action) return;
        setState(() {
          _action = next;
        });
        // Z2-oznámení: změnu režimu slyší jen uživatel bez aktivní čtečky
        // (vlastní TTS jedním kanálem). Při aktivní čtečce mlčíme — ta sama
        // oznámí vybraný segment (viz selected sémantika). Text = existující
        // nadpis režimu, žádné nové lokalizační řetězce.
        if (parent._isScreenReaderActive != true) {
          parent.announceEvent(switch (next) {
            _QuickMemAction.insert => parent._l10n.quickMemoryInsertTitle,
            _QuickMemAction.store => parent._l10n.quickMemorySaveTo,
            _QuickMemAction.recall => parent._l10n.quickMemoryRecallTitle,
          }, category: SpeechCategory.actionConfirm);
        }
      },
    );
  }

  /// Mřížka proměnných pro aktuální režim.
  /// Vložit -> symbol 'A' (display zůstává 'A*5'); Uložit -> STO logika;
  /// Vyvolat -> RCL logika (vloží numerickou hodnotu).
  Widget _modeContent(BuildContext context, _CalculatorScreenState parent) {
    switch (_action) {
      case _QuickMemAction.insert:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(parent._l10n.quickMemoryInsertTitle),
            ),
            const SizedBox(height: 8),
            _variableGrid(
              context,
              semanticLabelFor: (b) => parent._l10n.insertVariableButton(b),
              onSelect: (b) {
                parent.insertMemorySymbol(b);
                Navigator.pop(context);
              },
            ),
          ],
        );
      case _QuickMemAction.store:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(parent._l10n.quickMemorySaveTo),
            ),
            const SizedBox(height: 8),
            _variableGrid(
              context,
              semanticLabelFor: (b) => parent._l10n.saveToVariable(b),
              onSelect: (b) {
                parent.storeCurrentValueToMemory(b);
                Navigator.pop(context);
              },
            ),
          ],
        );
      case _QuickMemAction.recall:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(parent._l10n.quickMemoryRecallTitle),
            ),
            const SizedBox(height: 8),
            _variableGrid(
              context,
              semanticLabelFor: (b) => parent._l10n.recallFromVariableButton(b),
              onSelect: (b) {
                parent.recallMemoryVariable(b);
                Navigator.pop(context);
              },
            ),
          ],
        );
    }
  }
}

/// Režim rychlého dialogu paměti: tři jasně oddělené operace.
enum _QuickMemAction { insert, store, recall }

class _CurrencyManagerDialog extends StatefulWidget {
  final _CalculatorScreenState parent;
  const _CurrencyManagerDialog({required this.parent});
  @override
  State<_CurrencyManagerDialog> createState() => _CurrencyManagerDialogState();
}

class _CurrencyManagerDialogState extends State<_CurrencyManagerDialog> {
  late _CalculatorScreenState parent;
  late Map<String, double> _rates;
  final Map<String, TextEditingController> _rateControllers =
      <String, TextEditingController>{};

  TextEditingController _controllerFor(String code) {
    return _rateControllers.putIfAbsent(
      code,
      () => TextEditingController(
        text: _rates[code]!.toStringAsFixed(4).replaceAll('.', ','),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    parent = widget.parent;
    _rates = Map<String, double>.from(parent._currencyRates);
    for (final code in _rates.keys) {
      _controllerFor(code);
    }
  }

  @override
  void dispose() {
    for (final c in _rateControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sortedKeys = _rates.keys.toList()..sort();
    return AlertDialog(
      scrollable: false,
      insetPadding: parent._dialogInsetPadding(),
      semanticLabel: parent._l10n.currencyManageTitle,
      title: Semantics(
        header: true,
        child: Text(parent._l10n.currencyManageTitle),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (sortedKeys.isEmpty) Text(parent._l10n.currencyNoRates),
                ...sortedKeys.map((code) {
                final isCzk = code == 'CZK';
                final controller = _controllerFor(code);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 56,
                        child: Text(
                          code,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Expanded(
                        child: Semantics(
                          label: parent._l10n.currencyRateLabel(code),
                          child: TextField(
                            controller: controller,
                            enabled: !isCzk,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: isCzk
                                  ? parent._l10n.currencyCzkLocked
                                  : parent._l10n.currencyRateLabel(code),
                              isDense: true,
                              border: const OutlineInputBorder(),
                            ),
                            onSubmitted: (v) {
                              if (isCzk) return;
                              final parsed = double.tryParse(
                                v.replaceAll(',', '.').trim(),
                              );
                              if (parsed == null || parsed <= 0) {
                                parent.speak(parent._l10n.currencyInvalidRate);
                                parent._showAccessibleSnackBar(
                                  parent._l10n.currencyInvalidRate,
                                  scaffoldContext: context,
                                );
                                return;
                              }
                              setState(() => _rates[code] = parsed);
                              parent.speak(
                                parent._s(
                                  'Kurz $code nastaven na ${v.replaceAll('.', ',')}',
                                  'Rate $code set to $v',
                                ),
                              );
                            },
                            onChanged: (v) {
                              final parsed = double.tryParse(
                                v.replaceAll(',', '.').trim(),
                              );
                              if (parsed != null && parsed > 0 && !isCzk) {
                                _rates[code] = parsed;
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      if (!isCzk)
                        IconButton(
                          tooltip: parent._s(
                            'Smazat měnu $code',
                            'Delete $code',
                          ),
                          icon: const Icon(Icons.delete, size: 20),
                          onPressed: () {
                            _rateControllers[code]?.dispose();
                            _rateControllers.remove(code);
                            setState(() => _rates.remove(code));
                            parent.speak(
                              parent._s(
                                'Měna $code smazána',
                                'Currency $code deleted',
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 12),
              Semantics(
                label: parent._s('Přidat novou měnu', 'Add new currency'),
                child: FilledButton.icon(
                  onPressed: () async {
                    final code = await parent.showAppDialog<String>(
                      context: context,
                      dialogLabel: parent._l10n.currencyAddTitle,
                      builder: (dCtx) {
                        final ctrl = TextEditingController();
                        return AlertDialog(
                          scrollable: false,
                          insetPadding: parent._dialogInsetPadding(),
                          semanticLabel: parent._l10n.currencyAddTitle,
                          title: Semantics(
                            header: true,
                            child: Text(parent._l10n.currencyAddTitle),
                          ),
                          content: SingleChildScrollView(
                            child: TextField(
                              controller: ctrl,
                              autofocus: true,
                              textCapitalization: TextCapitalization.characters,
                              decoration: InputDecoration(
                                labelText: parent._l10n.currencyCodeLabel,
                                border: const OutlineInputBorder(),
                              ),
                              maxLength: 3,
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dCtx),
                              child: Text(parent._l10n.cancel),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(
                                dCtx,
                                ctrl.text.trim().toUpperCase(),
                              ),
                              child: Text(parent._l10n.currencyAddButton),
                            ),
                          ],
                        );
                      },
                    );
                    if (code != null && code.isNotEmpty) {
                      if (code.length != 3 ||
                          !RegExp(r'^[A-Z]{3}$').hasMatch(code)) {
                        if (mounted)
                          parent._showAccessibleSnackBar(
                            parent._s(
                              'Neplatný kód měny',
                              'Invalid currency code',
                            ),
                            scaffoldContext: context,
                          );
                        return;
                      }
                      if (_rates.containsKey(code)) {
                        if (mounted)
                          parent._showAccessibleSnackBar(
                            parent._s(
                              'Měna již existuje',
                              'Currency already exists',
                            ),
                            scaffoldContext: context,
                          );
                        return;
                      }
                      setState(() => _rates[code] = 1.0);
                      _controllerFor(code).text =
                          (1.0).toStringAsFixed(4).replaceAll('.', ',');
                      parent.speak(
                        parent._s('Měna $code přidána', 'Currency $code added'),
                      );
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: Text(parent._l10n.currencyAddTitle),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(parent._l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            // Validate
            for (final e in _rates.entries) {
              if (e.value <= 0) {
                parent._showAccessibleSnackBar(
                  '${parent._l10n.currencyInvalidRate}: ${e.key}',
                  scaffoldContext: context,
                );
                return;
              }
            }
            parent.setState(
              () => parent._currencyRates = Map<String, double>.from(_rates),
            );
            if (!parent._currencyRates.containsKey(parent._currencyFrom))
              parent._currencyFrom = 'CZK';
            if (!parent._currencyRates.containsKey(parent._currencyTo))
              parent._currencyTo = 'CZK';
            parent._saveCurrencyRates();
            parent.speak(parent._s('Kurzy uloženy', 'Rates saved'));
            Navigator.pop(context);
            parent.setState(() {});
          },
          child: Text(parent._l10n.confirmAction),
        ),
      ],
    );
  }
}

class _NewsDialog extends StatefulWidget {
  final _CalculatorScreenState parent;
  final GitHubReleaseInfo? initialFocusVersion;

  const _NewsDialog({required this.parent, this.initialFocusVersion});

  @override
  State<_NewsDialog> createState() => _NewsDialogState();
}

class _NewsDialogState extends State<_NewsDialog> {
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  // ignore: unused_field
  String? _errorType;
  List<GitHubReleaseInfo> _releases = [];
  int _currentPage = 1;
  bool _hasMore = true;
  bool _showingCached = false;
  String? _cachedTimestamp;

  @override
  void initState() {
    super.initState();
    _loadReleases();
  }

  Future<void> _loadReleases({bool loadMore = false}) async {
    if (loadMore) {
      if (_loadingMore || !_hasMore) return;
      setState(() {
        _loadingMore = true;
      });
    } else {
      setState(() {
        _loading = true;
        _error = null;
        _errorType = null;
        _showingCached = false;
        _cachedTimestamp = null;
        _currentPage = 1;
        _hasMore = true;
      });
    }

    final checker = GitHubReleaseChecker();
    final page = loadMore ? _currentPage + 1 : 1;
    final result = await checker.fetchRecentReleasesWithResult(
      owner: 'Johny45-open',
      repo: 'Mluvici_kalkulacka',
      perPage: 30,
      page: page,
    );
    checker.close();
    if (!mounted) return;

    if (result.isSuccess) {
      if (!loadMore) {
        await _saveCache(result.releases);
      }
      setState(() {
        if (loadMore) {
          _releases.addAll(result.releases);
          _currentPage = page;
          _loadingMore = false;
        } else {
          _releases = result.releases;
          _currentPage = 1;
          _loading = false;
        }
        _hasMore = result.releases.length == 30;
        if (_releases.isEmpty) {
          _error = widget.parent._s(
            'Žádné novinky nenalezeny.',
            'No release notes found.',
          );
          _errorType = 'empty';
        } else {
          _error = null;
          _errorType = null;
        }
        _showingCached = false;
        _cachedTimestamp = null;
      });

      if (!loadMore) {
        final focused = widget.initialFocusVersion;
        if (focused != null && result.releases.isNotEmpty) {
          final matching = _findVersion(
            result.releases,
            focused.normalizedVersion,
          );
          if (matching != null && matching.plainTextBody.isNotEmpty) {
            Future.delayed(const Duration(milliseconds: 600), () {
              if (mounted) {
                widget.parent.speak(
                  widget.parent._s(
                    'Novinky v této verzi. ${matching.plainTextBody}',
                    'What is new in this version. ${matching.plainTextBody}',
                  ),
                  force: true,
                );
              }
            });
          }
        }
      }
    } else {
      // Chyba
      if (!loadMore && _releases.isEmpty) {
        final cached = await _loadCached();
        if (cached != null && cached.releases.isNotEmpty) {
          setState(() {
            _loading = false;
            _loadingMore = false;
            _releases = cached.releases;
            _cachedTimestamp = cached.timestamp;
            _error = _errorMessageForType(result.errorType!);
            _errorType = result.errorType;
            _showingCached = true;
            _hasMore = false;
          });
        } else {
          setState(() {
            _loading = false;
            _loadingMore = false;
            _error = _errorMessageForType(result.errorType!);
            _errorType = result.errorType;
          });
        }
      } else if (loadMore) {
        setState(() {
          _loadingMore = false;
        });
        if (mounted) {
          widget.parent._showAccessibleSnackBar(
            _errorMessageForType(result.errorType!),
            scaffoldContext: context,
          );
        }
      } else {
        setState(() {
          _loading = false;
          _loadingMore = false;
          _error = _errorMessageForType(result.errorType!);
          _errorType = result.errorType;
        });
      }
    }
  }

  String _errorMessageForType(String type) {
    switch (type) {
      case 'offline':
        return widget.parent._s(
          'Novinky se nepodařilo načíst. Zkontrolujte připojení k internetu.',
          'News could not be loaded. Check your internet connection.',
        );
      case 'timeout':
        return widget.parent._s(
          'Načítání novinek vypršelo. Zkuste to znovu.',
          'Loading news timed out. Please try again.',
        );
      case 'rateLimit':
        return widget.parent._s(
          'Byl překročen limit GitHub API. Zkuste to znovu za hodinu.',
          'GitHub API rate limit exceeded. Please try again in an hour.',
        );
      case 'notFound':
        return widget.parent._s(
          'Repozitář nebo novinky nebyly nalezeny.',
          'Repository or release notes not found.',
        );
      case 'serverError':
        return widget.parent._s(
          'Chyba serveru GitHub. Zkuste to znovu později.',
          'GitHub server error. Please try again later.',
        );
      case 'empty':
        return widget.parent._s(
          'Žádné novinky nenalezeny.',
          'No release notes found.',
        );
      default:
        return widget.parent._s(
          'Novinky se nepodařilo načíst. Zkuste to znovu.',
          'News could not be loaded. Please try again.',
        );
    }
  }

  Future<void> _saveCache(List<GitHubReleaseInfo> releases) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = releases
          .map(
            (r) => {
              'tag_name': r.tagName,
              'html_url': r.htmlUrl,
              'body': r.body,
            },
          )
          .toList();
      await prefs.setString('news_cache_json', jsonEncode(jsonList));
      await prefs.setString(
        'news_cache_timestamp',
        DateTime.now().toIso8601String(),
      );
    } catch (_) {}
  }

  Future<({List<GitHubReleaseInfo> releases, String? timestamp})?>
  _loadCached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString('news_cache_json');
      final timestamp = prefs.getString('news_cache_timestamp');
      if (jsonStr == null) return null;
      final List<dynamic> decoded = jsonDecode(jsonStr) as List<dynamic>;
      final releases = decoded
          .whereType<Map<String, dynamic>>()
          .map(
            (m) => GitHubReleaseInfo(
              tagName: (m['tag_name'] as String?) ?? '',
              htmlUrl: m['html_url'] as String?,
              body: m['body'] as String?,
            ),
          )
          .toList();
      if (releases.isEmpty) return null;
      return (releases: releases, timestamp: timestamp);
    } catch (_) {
      return null;
    }
  }

  GitHubReleaseInfo? _findVersion(
    List<GitHubReleaseInfo> releases,
    String normalizedVersion,
  ) {
    for (final release in releases) {
      if (release.normalizedVersion == normalizedVersion) {
        return release;
      }
    }
    return null;
  }

  void _readRelease(GitHubReleaseInfo release) {
    final text = release.plainTextBody;
    if (text.isEmpty) {
      widget.parent.speak(
        widget.parent._s(
          'Tato verze nemá zveřejněné novinky.',
          'This version has no published release notes.',
        ),
        force: true,
      );
      return;
    }
    widget.parent.speak(
      widget.parent._s(
        'Verze ${release.normalizedVersion}. $text',
        'Version ${release.normalizedVersion}. $text',
      ),
      force: true,
    );
  }

  void _readAll() {
    if (_releases.isEmpty) {
      widget.parent.speak(
        widget.parent._s('Nemám co přečíst.', 'There is nothing to read.'),
        force: true,
      );
      return;
    }
    final buffer = StringBuffer();
    for (final release in _releases) {
      buffer.write(
        '${widget.parent._s('Verze', 'Version')} ${release.normalizedVersion}. ',
      );
      buffer.write(release.plainTextBody);
      buffer.write('. ');
    }
    widget.parent.speak(buffer.toString(), force: true);
  }

  Widget _buildReleaseTile(GitHubReleaseInfo release) {
    final body = release.plainTextBody;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Verze ${release.normalizedVersion}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 8),
        if (body.isEmpty)
          Text(widget.parent._s('Bez popisu novinek.', 'No release notes.'))
        else
          Text(body),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: Semantics(
            label: widget.parent._s(
              'Přečíst novinky verze ${release.normalizedVersion}',
              'Read release notes of version ${release.normalizedVersion}',
            ),
            child: ElevatedButton.icon(
              onPressed: () => _readRelease(release),
              icon: const Icon(Icons.volume_up),
              label: Text(widget.parent._s('Přečíst novinky', 'Read news')),
            ),
          ),
        ),
        const Divider(),
      ],
    );
  }

  String _formatCachedTimestamp(String? iso) {
    if (iso == null) return '';
    try {
      final dt = DateTime.parse(iso).toLocal();
      final d = dt.day.toString().padLeft(2, '0');
      final m = dt.month.toString().padLeft(2, '0');
      final y = dt.year.toString();
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return '$d.$m.$y $hh:$mm';
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding: widget.parent._dialogInsetPadding(),
      semanticLabel: widget.parent._s('Novinky', 'What is new'),
      title: Semantics(
        header: true,
        child: Text(widget.parent._s('Novinky', 'What is new')),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: _loading
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            : (_error != null && _releases.isEmpty)
            ? SingleChildScrollView(
                child: Semantics(
                  liveRegion: true,
                  header: true,
                  label: _error,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 16),
                      Semantics(
                        label: widget.parent._s(
                          'Zkusit znovu načíst novinky',
                          'Try loading news again',
                        ),
                        child: FilledButton.icon(
                          onPressed: () => _loadReleases(),
                          icon: const Icon(Icons.refresh),
                          label: Text(
                            widget.parent._s('Zkusit znovu', 'Retry'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : Scrollbar(
                thumbVisibility: true,
                child: SingleChildScrollView(
                  child: Semantics(
                    explicitChildNodes: true,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_showingCached && _error != null) ...[
                          Semantics(
                            liveRegion: true,
                            header: true,
                            label: _error,
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Theme.of(
                                  context,
                                ).colorScheme.errorContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _error!,
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onErrorContainer,
                                    ),
                                  ),
                                  if (_cachedTimestamp != null) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      widget.parent._s(
                                        'Zobrazeny poslední uložené novinky z ${_formatCachedTimestamp(_cachedTimestamp)}.',
                                        'Showing last saved news from ${_formatCachedTimestamp(_cachedTimestamp)}.',
                                      ),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onErrorContainer,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  Semantics(
                                    label: widget.parent._s(
                                      'Zkusit znovu načíst novinky',
                                      'Try loading news again',
                                    ),
                                    child: FilledButton.icon(
                                      onPressed: () => _loadReleases(),
                                      icon: const Icon(Icons.refresh),
                                      label: Text(
                                        widget.parent._s(
                                          'Zkusit znovu',
                                          'Retry',
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Semantics(
                            label: widget.parent._s(
                              'Přečíst všechny novinky',
                              'Read all release notes',
                            ),
                            child: FilledButton.icon(
                              autofocus: true,
                              onPressed: _readAll,
                              icon: const Icon(Icons.volume_up),
                              label: Text(
                                widget.parent._s('Přečíst vše', 'Read all'),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (widget.initialFocusVersion != null) ...[
                          Semantics(
                            header: true,
                            child: Text(
                              widget.parent._s(
                                'Co je nového v této verzi',
                                'What is new in this version',
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildReleaseTile(widget.initialFocusVersion!),
                          const SizedBox(height: 8),
                          Semantics(
                            header: true,
                            child: Text(
                              widget.parent._s(
                                'Starší verze',
                                'Older versions',
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ] else ...[
                          Semantics(
                            header: true,
                            child: Text(
                              widget.parent._s(
                                'Seznam novinek',
                                'Release list',
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        ..._releases
                            .where(
                              (release) =>
                                  widget.initialFocusVersion == null ||
                                  release.normalizedVersion !=
                                      widget
                                          .initialFocusVersion!
                                          .normalizedVersion,
                            )
                            .map(_buildReleaseTile),
                        if (_hasMore && !_showingCached) ...[
                          const SizedBox(height: 8),
                          Center(
                            child: _loadingMore
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: CircularProgressIndicator(),
                                  )
                                : Semantics(
                                    label: widget.parent._s(
                                      'Načíst starší verze novinek',
                                      'Load older release notes',
                                    ),
                                    child: FilledButton.tonalIcon(
                                      onPressed: () =>
                                          _loadReleases(loadMore: true),
                                      icon: const Icon(Icons.expand_more),
                                      label: Text(
                                        widget.parent._s(
                                          'Načíst starší verze',
                                          'Load older versions',
                                        ),
                                      ),
                                    ),
                                  ),
                          ),
                        ],
                        if (!_hasMore && _releases.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Center(
                            child: Text(
                              widget.parent._s(
                                'Žádné další verze.',
                                'No more versions.',
                              ),
                              style: const TextStyle(
                                fontSize: 12,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.parent._s('Zavřít', 'Close')),
        ),
      ],
    );
  }
}

class _AccessibilityDialog extends StatefulWidget {
  final _CalculatorScreenState parent;
  const _AccessibilityDialog({required this.parent});
  @override
  State<_AccessibilityDialog> createState() => _AccessibilityDialogState();
}

class _AccessibilityDialogState extends State<_AccessibilityDialog> {
  String? _selectedProfileId;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _selectedProfileId = widget.parent._activeProfileId;
  }

  void _openEditor() {
    if (_selectedProfileId == null) {
      widget.parent.speak(
        widget.parent._s('Nejprve vyberte profil', 'Select a profile first'),
      );
      return;
    }
    if (!widget.parent._profilesLoaded) {
      widget.parent.speak(
        widget.parent._s(
          'Profily se ještě načítají, zkuste to znovu.',
          'Profiles are still loading, please try again.',
        ),
      );
      return;
    }
    final ok = widget.parent.startEditingProfile(_selectedProfileId!);
    if (!ok) return;
    final editingId = _selectedProfileId!;
    final profileForName = widget.parent._profiles.firstWhere(
      (p) => p.id == editingId,
      orElse: () => widget.parent._getActiveAccessibilityProfile(),
    );
    // Název trasy NESMÍ obsahovat dvojtečku: Navigator parsuje
    // routeSettings.name přes Uri.parse (SystemNavigator
    // .routeInformationUpdated) a „Upravit profil: X“ by spadlo
    // s FormatException (dvojtečka + mezera = neplatné URI schéma).
    // Přístupný název dialogu drží semanticLabel v
    // _AccessibilityProfileEditorDialog (s dvojtečkou); fallback na
    // Windows je u tohoto dialogu vypnutý, aby se jméno neoznamovalo
    // dvakrát.
    final routeName =
        'Upravit profil ${widget.parent._displayProfileName(profileForName)}';
    widget.parent
        .showAppDialog<AccessibilityEditorResult>(
          context: context,
          dialogLabel: routeName,
          announceRouteNameOnWindows: false,
          builder: (ctx) =>
              _AccessibilityProfileEditorDialog(parent: widget.parent),
        )
        .then((result) {
          if (!mounted) return;
          if (result != null) {
            if (result.noChange) {
              final msg = widget.parent._s(
                'Profil ${widget.parent._displayProfileName(profileForName)} nebyl změněn',
                'Profile ${widget.parent._displayProfileName(profileForName)} was not changed',
              );
              setState(() {
                _statusMessage = msg;
              });
              widget.parent.announceEvent(
                msg,
                category: SpeechCategory.actionConfirm,
                interruptCurrentSpeech: true,
              );
            } else if (result.saved) {
              final msg = widget.parent._s(
                'Profil ${result.profileName} byl úspěšně uložen',
                'Profile ${result.profileName} was successfully saved',
              );
              setState(() {
                _statusMessage = msg;
              });
              widget.parent.announceEvent(
                msg,
                category: SpeechCategory.actionConfirm,
                interruptCurrentSpeech: true,
              );
            }
          }
          setState(() {});
        });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding: widget.parent._dialogInsetPadding(),
      semanticLabel: widget.parent._l10n.accessibilitySettings,
      title: Semantics(
        header: true,
        child: Text(widget.parent._l10n.accessibilitySettings),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_statusMessage != null) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Text(
                  _statusMessage!,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
            _CollapsibleSection(
               title: widget.parent._l10n.globalSettingsSection,
               onExpandedChanged: (title, expanded) =>
                   widget.parent._announceCollapsibleSectionToggle(title, expanded),
              children: [
                _GlobalSettingsControls(
                  parent: widget.parent,
                  onChanged: () => setState(() {}),
                ),
                const Divider(),
                _ResultDisplayAppearanceSection(
                  parent: widget.parent,
                  onChanged: () => setState(() {}),
                ),
              ],
            ),
            const Divider(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  label: widget.parent._l10n.accessibilityProfileSection,
                  child: ExcludeSemantics(
                    child: Text(
                      widget.parent._l10n.accessibilityProfileSection,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Semantics(
                  liveRegion: true,
                  header: true,
                  label: widget.parent._l10n.activeProfile(
                    widget.parent._displayProfileName(
                      widget.parent._getActiveAccessibilityProfile(),
                    ),
                  ),
                  child: ExcludeSemantics(
                    child: Text(
                      widget.parent._l10n.activeProfile(
                        widget.parent._displayProfileName(
                          widget.parent._getActiveAccessibilityProfile(),
                        ),
                      ),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Profily – výběr k editaci (nikoli aktivace)
                if (!widget.parent._profilesLoaded)
                  Semantics(
                    liveRegion: true,
                    label: widget.parent._s(
                      'Profily se načítají',
                      'Profiles loading',
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 8),
                          Text(
                            widget.parent._s(
                              'Načítám profily…',
                              'Loading profiles…',
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Semantics(
                    label: widget.parent._s(
                      'Seznam profilů, vyberte profil k úpravě',
                      'Profile list, select profile to edit',
                    ),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: widget.parent._effectiveProfiles.map((profile) {
                        final isActive =
                            profile.id ==
                            widget.parent._getActiveAccessibilityProfile().id;
                        final isSelected = profile.id == _selectedProfileId;
                        final displayName = widget.parent._displayProfileName(
                          profile,
                        );
                        final label =
                            displayName +
                            (isActive
                                ? widget.parent._s(', aktivní', ', active')
                                : '') +
                            (isSelected
                                ? widget.parent._s(
                                    ', vybrán k úpravě',
                                    ', selected for editing',
                                  )
                                : '') +
                            (profile.isBuiltIn
                                ? widget.parent._s(', vestavěný', ', built-in')
                                : '');
                        return ElevatedButton(
                          style: isSelected
                              ? ElevatedButton.styleFrom(
                                  backgroundColor: Theme.of(
                                    context,
                                  ).colorScheme.secondary,
                                  foregroundColor: Theme.of(
                                    context,
                                  ).colorScheme.onSecondary,
                                  side: BorderSide(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                    width: 2,
                                  ),
                                )
                              : isActive
                              ? ElevatedButton.styleFrom(
                                  backgroundColor: Theme.of(
                                    context,
                                  ).colorScheme.primary,
                                  foregroundColor: Theme.of(
                                    context,
                                  ).colorScheme.onPrimary,
                                )
                              : null,
                          onPressed: !widget.parent._profilesLoaded
                              ? null
                              : () {
                                  setState(
                                    () => _selectedProfileId = profile.id,
                                  );
                                  widget.parent.speak(label);
                                },
                          child: Semantics(
                            selected: isSelected,
                            child: Text(displayName, semanticsLabel: label),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                const SizedBox(height: 8),
                // Management – operace nad vybraným profilem (výběr ≠ aktivace)
                Builder(
                  builder: (ctx) {
                    final selId = _selectedProfileId;
                    final selProfile = selId == null
                        ? null
                        : widget.parent._profiles.firstWhere(
                            (p) => p.id == selId,
                            orElse: () =>
                                widget.parent._getActiveAccessibilityProfile(),
                          );
                    final selIsBuiltIn = selProfile?.isBuiltIn ?? true;
                    final selName = selProfile == null
                        ? ''
                        : widget.parent._displayProfileName(selProfile);
                    final profilesReady = widget.parent._profilesLoaded;
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          icon: const Icon(Icons.edit, size: 18),
                          label: Text(
                            widget.parent._s('Upravit', 'Edit'),
                            semanticsLabel: selId == null
                                ? widget.parent._s(
                                    'Upravit profil – nejprve vyberte profil',
                                    'Edit profile – select a profile first',
                                  )
                                : widget.parent._s(
                                    'Upravit profil $selName',
                                    'Edit profile $selName',
                                  ),
                          ),
                          onPressed: (selId == null || !profilesReady)
                              ? null
                              : _openEditor,
                        ),
                        FilledButton.icon(
                          icon: const Icon(Icons.check_circle, size: 18),
                          label: Text(
                            widget.parent._s('Aktivovat', 'Activate'),
                            semanticsLabel: selId == null
                                ? widget.parent._s(
                                    'Aktivovat profil – nejprve vyberte profil',
                                    'Activate profile – select a profile first',
                                  )
                                : widget.parent._s(
                                    'Aktivovat profil $selName',
                                    'Activate profile $selName',
                                  ),
                          ),
                          onPressed: (selId == null || !profilesReady)
                              ? null
                              : () {
                                  final p = widget.parent._profiles.firstWhere(
                                    (e) => e.id == selId,
                                    orElse: () => widget.parent
                                        ._getActiveAccessibilityProfile(),
                                  );
                                  // Guard: ensure p.id == selId (exists in _profiles)
                                  if (p.id != selId) {
                                    widget.parent.speak(
                                      widget.parent._s(
                                        'Profil neexistuje',
                                        'Profile does not exist',
                                      ),
                                    );
                                    return;
                                  }
                                  widget.parent.applyAccessibilityProfile(
                                    p,
                                    announcement: widget.parent._l10n
                                        .profileChangedTo(selName),
                                  );
                                  setState(() {});
                                },
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.add, size: 18),
                          label: Text(
                            widget.parent._s('Nový profil', 'New profile'),
                            semanticsLabel: widget.parent._s(
                              'Vytvořit nový profil',
                              'Create new profile',
                            ),
                          ),
                          onPressed: !profilesReady
                              ? null
                              : () {
                                  Navigator.pop(context);
                                  widget.parent._showCreateProfileDialog();
                                },
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.restart_alt, size: 18),
                          label: Text(
                            widget.parent._s('Obnovit výchozí', 'Reset'),
                            semanticsLabel: selId == null
                                ? widget.parent._s(
                                    'Obnovit výchozí nastavení profilu',
                                    'Reset profile to defaults',
                                  )
                                : widget.parent._s(
                                    'Obnovit profil $selName',
                                    'Reset profile $selName',
                                  ),
                          ),
                          onPressed: (selId == null || !profilesReady)
                              ? null
                              : () {
                                  widget.parent._confirmResetProfileForId(
                                    context,
                                    selId,
                                  );
                                },
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.edit, size: 18),
                          label: Text(
                            widget.parent._s('Přejmenovat', 'Rename'),
                            semanticsLabel: selIsBuiltIn
                                ? widget.parent._s(
                                    'Přejmenovat profil $selName – nelze, vestavěný profil',
                                    'Rename profile $selName – cannot, built-in profile',
                                  )
                                : widget.parent._s(
                                    'Přejmenovat profil $selName',
                                    'Rename profile $selName',
                                  ),
                          ),
                          onPressed:
                              (selId == null || selIsBuiltIn || !profilesReady)
                              ? null
                              : () {
                                  Navigator.pop(context);
                                  widget.parent._showRenameProfileDialogForId(
                                    selId,
                                  );
                                },
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.delete, size: 18),
                          label: Text(
                            widget.parent._s('Smazat', 'Delete'),
                            semanticsLabel: selIsBuiltIn
                                ? widget.parent._s(
                                    'Smazat profil $selName – nelze, vestavěný profil',
                                    'Delete profile $selName – cannot, built-in profile',
                                  )
                                : widget.parent._s(
                                    'Smazat profil $selName',
                                    'Delete profile $selName',
                                  ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                          ),
                          onPressed:
                              (selId == null || selIsBuiltIn || !profilesReady)
                              ? null
                              : () {
                                  widget.parent._confirmDeleteProfileForId(
                                    context,
                                    selId,
                                    parentDialogContext: context,
                                  );
                                },
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Semantics(
              button: true,
              label: widget.parent._s(
                'Spustit průvodce prvním spuštěním',
                'Run the first-start guide',
              ),
              hint: widget.parent._s(
                'Otevře návod k ovládání kalkulačky bez změny nastavení',
                'Opens the calculator guide without changing settings',
              ),
              child: ElevatedButton.icon(
                icon: const Icon(Icons.play_circle_outline),
                onPressed: () {
                  Navigator.pop(context);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (widget.parent.mounted) {
                      widget.parent._showTutorialDialog();
                    }
                  });
                },
                label: Text(widget.parent._s('Spustit průvodce', 'Run guide')),
              ),
            ),
            Semantics(
              header: true,
              label: widget.parent._l10n.dataManagementSection,
              child: ExcludeSemantics(
                child: Text(
                  widget.parent._l10n.dataManagementSection,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Semantics(
                  button: true,
                  label: widget.parent._l10n.backupData,
                  hint: widget.parent._s(
                    'Vytvoří ZIP zálohu nastavení, historie a statistik',
                    'Creates a ZIP backup of settings, history and statistics',
                  ),
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.backup, size: 18),
                    label: Text(widget.parent._l10n.backupData),
                    onPressed: () {
                      Navigator.pop(context);
                      Future.delayed(const Duration(milliseconds: 200), () {
                        if (widget.parent.mounted) {
                          widget.parent._exportBackup();
                        }
                      });
                    },
                  ),
                ),
                Semantics(
                  button: true,
                  label: widget.parent._l10n.restoreData,
                  hint: widget.parent._s(
                    'Obnoví data ze zálohy; nejdřív vyžaduje potvrzení',
                    'Restores data from a backup; asks for confirmation first',
                  ),
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.restore, size: 18),
                    label: Text(widget.parent._l10n.restoreData),
                    onPressed: () {
                      Navigator.pop(context);
                      Future.delayed(const Duration(milliseconds: 200), () {
                        if (widget.parent.mounted) {
                          widget.parent._confirmAndImportBackup();
                        }
                      });
                    },
                  ),
                ),
                Semantics(
                  button: true,
                  label: widget.parent._s(
                    'Importovat konfiguraci (kontrakt)',
                    'Import configuration (contract)',
                  ),
                  hint: widget.parent._s(
                    'Vybere JSON soubor s konfigurací a importuje jej',
                    'Pick a JSON configuration file and import it',
                  ),
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.file_download, size: 18),
                    label: Text(
                      widget.parent._s(
                        'Importovat konfiguraci',
                        'Import configuration',
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      Future.delayed(const Duration(milliseconds: 200), () {
                        if (widget.parent.mounted)
                          widget.parent._importContract();
                      });
                    },
                  ),
                ),
                Semantics(
                  button: true,
                  label: widget.parent._s(
                    'Exportovat konfiguraci (kontrakt)',
                    'Export configuration (contract)',
                  ),
                  hint: widget.parent._s(
                    'Exportuje aktuální konfiguraci ke sdílení',
                    'Exports current configuration for sharing',
                  ),
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.file_upload, size: 18),
                    label: Text(
                      widget.parent._s(
                        'Exportovat konfiguraci',
                        'Export configuration',
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      Future.delayed(const Duration(milliseconds: 200), () {
                        if (widget.parent.mounted)
                          widget.parent._exportContract();
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Divider(),
            Semantics(
              label: widget.parent._s(
                'Nastavení profilu upravíte stiskem Upravit u vybraného profilu',
                'Edit profile settings via Edit button for selected profile',
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  widget.parent._s(
                    'Nastavení profilu upravíte stiskem Upravit u vybraného profilu.',
                    'Edit profile settings via Edit button for selected profile.',
                  ),
                  style: TextStyle(fontStyle: FontStyle.italic),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const Divider(),
            // Řádek verze: jediný aktivovatelný prvek, dynamický popisek
            // včetně čísla sestavení. Vnitřní Text je z přístupnosti
            // vyloučen, aby se verze neohlašovala duplicitně (popisek +
            // textový uzel). ValueListenableBuilder překreslí vizuál
            // i popisek již otevřeného dialogu po dokončení async loadu.
            // Aktivace (tap i TalkBack) jde jedinou obsluhou _handleDevTap.
            ValueListenableBuilder<String>(
              valueListenable: widget.parent._appVersionNotifier,
              builder: (context, version, _) {
                final versionTag = version.isEmpty ? null : 'v$version';
                final label = versionTag == null
                    ? widget.parent._s(
                        'Verze aplikace se načítá, 7× klepněte pro vývojářský režim',
                        'App version loading, tap 7 times for developer mode',
                      )
                    : widget.parent._s(
                        'Verze aplikace $versionTag, 7× klepněte pro vývojářský režim',
                        'App version $versionTag, tap 7 times for developer mode',
                      );
                return Semantics(
                  label: label,
                  button: true,
                  child: InkWell(
                    onTap: () => widget.parent._handleDevTap(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Center(
                        child: ExcludeSemantics(
                          child: Text(
                            versionTag ??
                                widget.parent._s(
                                  'Načítání verze…',
                                  'Loading version…',
                                ),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.grey,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },
          child: Text(widget.parent._l10n.done),
        ),
      ],
    );
  }
}
