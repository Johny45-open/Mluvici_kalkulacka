import 'dart:async';

import 'package:flutter/material.dart';

import 'financial_calculations.dart';
import 'l10n/app_localizations.dart';

enum FinancialWizardPrefillSource { none, current, history }

enum FinancialWizardAnnouncementKind { info, error }

typedef FinancialWizardAnnounce =
    Future<void> Function(
      String message, {
      required FinancialWizardAnnouncementKind kind,
      bool interruptCurrentSpeech,
    });

class FinancialWizardDialog extends StatefulWidget {
  const FinancialWizardDialog({
    super.key,
    required this.l10n,
    required this.initialMethod,
    required this.initialInput,
    required this.prefillSource,
    required this.onSubmit,
    required this.onCancel,
    required this.announce,
  });

  final AppLocalizations l10n;
  final FinancialMethod initialMethod;
  final String initialInput;
  final FinancialWizardPrefillSource prefillSource;
  final void Function(FinancialMethod method, String rawInput) onSubmit;
  final void Function() onCancel;
  final FinancialWizardAnnounce announce;

  @override
  State<FinancialWizardDialog> createState() => _FinancialWizardDialogState();
}

class _FocusFirstSegment extends StatefulWidget {
  const _FocusFirstSegment({super.key});

  @override
  State<_FocusFirstSegment> createState() => _FocusFirstSegmentState();
}

class _FocusFirstSegmentState extends State<_FocusFirstSegment> {
  void focusFirst() {
    final policy = FocusTraversalGroup.of(context);
    final scope = FocusScope.of(context);
    final first = policy.findFirstFocus(scope, ignoreCurrentFocus: true);
    if (first != null) {
      policy.requestFocusCallback(first);
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _FinancialWizardDialogState extends State<FinancialWizardDialog> {
  static const String _k0Key = 'financial_k0_field';
  static const String _dKey = 'financial_d_field';
  static const String _uKey = 'financial_u_field';
  static const String _nKey = 'financial_n_field';

  late final TextEditingController _k0Controller;
  late final TextEditingController _dController;
  late final TextEditingController _uController;
  late final TextEditingController _nController;

  late final FocusNode _k0FocusNode;
  late final FocusNode _dFocusNode;
  late final FocusNode _uFocusNode;
  late final FocusNode _nFocusNode;
  final GlobalKey<_FocusFirstSegmentState> _firstSegmentKey = GlobalKey();

  late FinancialMethod _method;
  int _step = 1;
  int _stepGeneration = 0;
  String? _errorMessage;
  String? _errorFieldKey;
  bool _initialAnnouncementSent = false;
  ModalRoute<dynamic>? _route;
  Animation<double>? _routeAnimation;

  @override
  void initState() {
    super.initState();
    _method = widget.initialMethod;
    final parts = _splitInitialInput();
    _k0Controller = TextEditingController(text: parts[0]);
    _dController = TextEditingController(text: parts[1]);
    _uController = TextEditingController(text: parts[2]);
    _nController = TextEditingController(text: parts[3]);
    _k0FocusNode = FocusNode();
    _dFocusNode = FocusNode();
    _uFocusNode = FocusNode();
    _nFocusNode = FocusNode();
  }

  List<String> _splitInitialInput() {
    if (widget.initialInput.trim().isEmpty) {
      return List.filled(4, '');
    }
    final parts = widget.initialInput.split(';');
    if (parts.length != 4) return List.filled(4, '');
    return List<String>.from(parts);
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_handleRouteStatus);
    _route = null;
    _routeAnimation = null;
    _k0Controller.dispose();
    _dController.dispose();
    _uController.dispose();
    _nController.dispose();
    _k0FocusNode.dispose();
    _dFocusNode.dispose();
    _uFocusNode.dispose();
    _nFocusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (identical(route, _route)) return;
    _routeAnimation?.removeStatusListener(_handleRouteStatus);
    _route = route;
    _routeAnimation = route?.animation;
    _routeAnimation?.addStatusListener(_handleRouteStatus);
    if (_routeAnimation?.status == AnimationStatus.completed) {
      _handleRouteStatus(AnimationStatus.completed);
    }
  }

  void _handleRouteStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _initialAnnouncementSent) {
      return;
    }
    _initialAnnouncementSent = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _route?.isCurrent != true) return;
      _focusStep();
      unawaited(_announceCurrentStep());
    });
  }

  String _stepTitle() => switch (_step) {
    1 => widget.l10n.financialWizardStep1Title,
    2 => widget.l10n.financialWizardStep2Title,
    3 => widget.l10n.financialWizardStep3Title,
    4 => widget.l10n.financialWizardStep4Title,
    _ => widget.l10n.financialWizardStep5Title,
  };

  String _stepHelp() => switch (_step) {
    1 => widget.l10n.financialWizardStep1Help,
    2 => widget.l10n.financialWizardStep2Help,
    3 => widget.l10n.financialWizardStep3Help,
    4 => widget.l10n.financialWizardStep4Help,
    _ => widget.l10n.financialWizardStep5Help,
  };

  Future<void> _announceCurrentStep() async {
    final text = widget.l10n.financialWizardStepAnnouncement(
      _step,
      _stepTitle(),
    );
    final buffer = StringBuffer(text);
    if (_step == 1) {
      buffer.write(' ');
      buffer.write(
        widget.prefillSource == FinancialWizardPrefillSource.none
            ? widget.l10n.financialWizardEmpty
            : widget.prefillSource == FinancialWizardPrefillSource.current
            ? widget.l10n.financialWizardPrefilledCurrent
            : widget.l10n.financialWizardPrefilledHistory,
      );
    } else {
      buffer.write(' ');
      buffer.write(_stepHelp());
    }
    await widget.announce(
      buffer.toString(),
      kind: FinancialWizardAnnouncementKind.info,
    );
  }

  void _focusStep() {
    switch (_step) {
      case 1:
        _firstSegmentKey.currentState?.focusFirst();
      case 2:
        _k0FocusNode.requestFocus();
      case 3:
        _dFocusNode.requestFocus();
      case 4:
        _uFocusNode.requestFocus();
      case 5:
        _nFocusNode.requestFocus();
    }
  }

  void _changeStep(int next) {
    final generation = ++_stepGeneration;
    setState(() {
      _step = next;
      _errorMessage = null;
      _errorFieldKey = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || generation != _stepGeneration) return;
      _focusStep();
      unawaited(_announceCurrentStep());
    });
  }

  String _rawInput() => [
    _k0Controller.text,
    _dController.text,
    _uController.text,
    _nController.text,
  ].join(';');

  double? _parseDouble(String text) {
    final cleaned = text.trim().replaceAll(',', '.');
    return double.tryParse(cleaned);
  }

  FinancialInputException? _validateK0() {
    final value = _parseDouble(_k0Controller.text);
    if (value == null) {
      return const FinancialInputException(
        'invalid principal',
        kind: FinancialErrorKind.invalidNumber,
      );
    }
    if (!value.isFinite) {
      return const FinancialInputException(
        'non-finite principal',
        kind: FinancialErrorKind.nonFinite,
      );
    }
    if (value < 0) {
      return const FinancialInputException(
        'negative principal',
        kind: FinancialErrorKind.negativePrincipal,
      );
    }
    return null;
  }

  FinancialInputException? _validateD() {
    final value = _parseDouble(_dController.text);
    if (value == null) {
      return const FinancialInputException(
        'invalid tax',
        kind: FinancialErrorKind.invalidNumber,
      );
    }
    if (!value.isFinite) {
      return const FinancialInputException(
        'non-finite tax',
        kind: FinancialErrorKind.nonFinite,
      );
    }
    if (value < 0 || value > 100) {
      return const FinancialInputException(
        'tax out of range',
        kind: FinancialErrorKind.taxOutOfRange,
      );
    }
    return null;
  }

  FinancialInputException? _validateU() {
    final value = _parseDouble(_uController.text);
    if (value == null) {
      return const FinancialInputException(
        'invalid interest',
        kind: FinancialErrorKind.invalidNumber,
      );
    }
    if (!value.isFinite) {
      return const FinancialInputException(
        'non-finite interest',
        kind: FinancialErrorKind.nonFinite,
      );
    }
    if (value < 0) {
      return const FinancialInputException(
        'negative interest',
        kind: FinancialErrorKind.negativeInterest,
      );
    }
    return null;
  }

  FinancialInputException? _validateN() {
    final value = _parseDouble(_nController.text);
    if (value == null) {
      return const FinancialInputException(
        'invalid years',
        kind: FinancialErrorKind.invalidNumber,
      );
    }
    if (!value.isFinite) {
      return const FinancialInputException(
        'non-finite years',
        kind: FinancialErrorKind.nonFinite,
      );
    }
    if (value != value.truncateToDouble()) {
      return const FinancialInputException(
        'years must be integer',
        kind: FinancialErrorKind.yearsNotInteger,
      );
    }
    if (value < 0) {
      return const FinancialInputException(
        'negative years',
        kind: FinancialErrorKind.negativeYears,
      );
    }
    return null;
  }

  ({String key, FinancialInputException error})? _validateThrough(int count) {
    final checks = <(String, FinancialInputException?)>[
      (_k0Key, _validateK0()),
      (_dKey, _validateD()),
      (_uKey, _validateU()),
      (_nKey, _validateN()),
    ];
    for (final index in Iterable.generate(count)) {
      if (index >= checks.length) break;
      final error = checks[index].$2;
      if (error != null) return (key: checks[index].$1, error: error);
    }
    return null;
  }

  String _localizedError(FinancialErrorKind kind) => switch (kind) {
    FinancialErrorKind.invalidFormat => widget.l10n.financialErrorInvalidFormat,
    FinancialErrorKind.invalidNumber => widget.l10n.financialErrorInvalidNumber,
    FinancialErrorKind.nonFinite => widget.l10n.financialErrorNonFinite,
    FinancialErrorKind.negativePrincipal =>
      widget.l10n.financialErrorNegativePrincipal,
    FinancialErrorKind.taxOutOfRange => widget.l10n.financialErrorTaxOutOfRange,
    FinancialErrorKind.negativeInterest =>
      widget.l10n.financialErrorNegativeInterest,
    FinancialErrorKind.yearsNotInteger =>
      widget.l10n.financialErrorYearsNotInteger,
    FinancialErrorKind.negativeYears => widget.l10n.financialErrorNegativeYears,
    FinancialErrorKind.overflow => widget.l10n.financialErrorOverflow,
    FinancialErrorKind.other => widget.l10n.financialErrorInvalidNumber,
  };

  void _showError(String key, String message) {
    setState(() {
      _errorFieldKey = key;
      _errorMessage = message;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _focusField(key);
      unawaited(
        widget.announce(message, kind: FinancialWizardAnnouncementKind.error),
      );
    });
  }

  void _showGeneralError(String message) {
    setState(() {
      _errorFieldKey = null;
      _errorMessage = message;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _k0FocusNode.requestFocus();
      unawaited(
        widget.announce(message, kind: FinancialWizardAnnouncementKind.error),
      );
    });
  }

  void _focusField(String? key) {
    switch (key) {
      case _k0Key:
        _k0FocusNode.requestFocus();
      case _dKey:
        _dFocusNode.requestFocus();
      case _uKey:
        _uFocusNode.requestFocus();
      case _nKey:
        _nFocusNode.requestFocus();
      case _:
        _firstSegmentKey.currentState?.focusFirst();
    }
  }

  double _compute() {
    final inputs = parseFinancialInput(_rawInput());
    return _method == FinancialMethod.simple
        ? simpleInterest(
            principal: inputs.principal,
            taxPercent: inputs.taxPercent,
            annualInterestPercent: inputs.annualInterestPercent,
            years: inputs.years,
          )
        : compoundInterest(
            principal: inputs.principal,
            taxPercent: inputs.taxPercent,
            annualInterestPercent: inputs.annualInterestPercent,
            years: inputs.years,
          );
  }

  void _next() {
    if (_step == 5) {
      _submit();
      return;
    }
    final error = _validateThrough(_step - 1);
    if (error != null) {
      _showError(error.key, _localizedError(error.error.kind));
      return;
    }
    _changeStep(_step + 1);
  }

  void _submit() {
    final error = _validateThrough(4);
    if (error != null) {
      _showError(error.key, _localizedError(error.error.kind));
      return;
    }
    try {
      _compute();
    } on FinancialInputException catch (exception) {
      _showGeneralError(_localizedError(exception.kind));
      return;
    } catch (_) {
      _showGeneralError(widget.l10n.financialWizardSubmitError);
      return;
    }
    final method = _method;
    final raw = _rawInput();
    Navigator.pop(context);
    widget.onSubmit(method, raw);
  }

  void _cancel() {
    widget.onCancel();
    Navigator.pop(context);
  }

  Widget _buildField({
    required String key,
    required TextEditingController controller,
    required FocusNode focusNode,
    required String label,
    required String hint,
    required String helper,
    required TextInputType keyboardType,
    String? errorText,
  }) {
    return TextField(
      key: ValueKey(key),
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helper,
        errorText: errorText,
        border: const OutlineInputBorder(),
      ),
      textInputAction: _step == 5 ? TextInputAction.done : TextInputAction.next,
      onSubmitted: (_) {
        if (_step == 5) {
          _submit();
        } else {
          _next();
        }
      },
    );
  }

  Widget _buildStepFields({
    required String title,
    required String help,
    required Widget field,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(help),
        const SizedBox(height: 12),
        field,
      ],
    );
  }

  Widget _buildStepContent() {
    final l10n = widget.l10n;
    final content = switch (_step) {
      1 => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FocusFirstSegment(key: _firstSegmentKey),
          Text(
            l10n.financialWizardStep1Title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(l10n.financialWizardStep1Help),
          const SizedBox(height: 12),
          SegmentedButton<FinancialMethod>(
            segments: [
              ButtonSegment<FinancialMethod>(
                value: FinancialMethod.simple,
                label: Text(l10n.financialSimpleLabel),
              ),
              ButtonSegment<FinancialMethod>(
                value: FinancialMethod.compound,
                label: Text(l10n.financialCompoundLabel),
              ),
            ],
            selected: {_method},
            onSelectionChanged: (selection) {
              if (selection.isEmpty) return;
              setState(() => _method = selection.first);
            },
          ),
        ],
      ),
      2 => _buildStepFields(
        title: l10n.financialWizardStep2Title,
        help: l10n.financialWizardStep2Help,
        field: _buildField(
          key: _k0Key,
          controller: _k0Controller,
          focusNode: _k0FocusNode,
          label: l10n.financialWizardStep2Label,
          hint: l10n.financialWizardStep2Hint,
          helper: l10n.financialWizardStep2Helper,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          errorText: _errorFieldKey == _k0Key ? _errorMessage : null,
        ),
      ),
      3 => _buildStepFields(
        title: l10n.financialWizardStep3Title,
        help: l10n.financialWizardStep3Help,
        field: _buildField(
          key: _dKey,
          controller: _dController,
          focusNode: _dFocusNode,
          label: l10n.financialWizardStep3Label,
          hint: l10n.financialWizardStep3Hint,
          helper: l10n.financialWizardStep3Helper,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          errorText: _errorFieldKey == _dKey ? _errorMessage : null,
        ),
      ),
      4 => _buildStepFields(
        title: l10n.financialWizardStep4Title,
        help: l10n.financialWizardStep4Help,
        field: _buildField(
          key: _uKey,
          controller: _uController,
          focusNode: _uFocusNode,
          label: l10n.financialWizardStep4Label,
          hint: l10n.financialWizardStep4Hint,
          helper: l10n.financialWizardStep4Helper,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          errorText: _errorFieldKey == _uKey ? _errorMessage : null,
        ),
      ),
      _ => _buildStepFields(
        title: l10n.financialWizardStep5Title,
        help: l10n.financialWizardStep5Help,
        field: _buildField(
          key: _nKey,
          controller: _nController,
          focusNode: _nFocusNode,
          label: l10n.financialWizardStep5Label,
          hint: l10n.financialWizardStep5Hint,
          helper: l10n.financialWizardStep5Helper,
          keyboardType: TextInputType.number,
          errorText: _errorFieldKey == _nKey ? _errorMessage : null,
        ),
      ),
    };
    if (_errorMessage == null || _errorFieldKey != null) return content;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _errorMessage!,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        const SizedBox(height: 8),
        content,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _cancel();
      },
      child: AlertDialog(
        semanticLabel: l10n.financialWizardTitle,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        title: Semantics(
          header: true,
          child: Text(l10n.financialWizardStepHeader(_step)),
        ),
        content: SingleChildScrollView(
          child: FocusTraversalGroup(
            policy: ReadingOrderTraversalPolicy(),
            child: _buildStepContent(),
          ),
        ),
        actions: [
          TextButton(
            key: const ValueKey('financial_wizard_cancel'),
            onPressed: _cancel,
            child: Text(l10n.financialWizardCancel),
          ),
          if (_step > 1)
            TextButton(
              key: const ValueKey('financial_wizard_back'),
              onPressed: () => _changeStep(_step - 1),
              child: Text(l10n.financialWizardBack),
            ),
          TextButton(
            key: ValueKey(
              _step == 5
                  ? 'financial_wizard_calculate'
                  : 'financial_wizard_next',
            ),
            onPressed: _next,
            child: Text(
              _step == 5
                  ? l10n.financialWizardCalculate
                  : l10n.financialWizardNext,
            ),
          ),
        ],
      ),
    );
  }
}
