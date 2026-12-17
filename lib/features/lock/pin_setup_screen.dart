// © 2026 G-SS CO.,LTD
import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../theme/brand.dart';
import 'lock_screen.dart';
import 'lock_service.dart';

/// SCR-13 EVT-SCR13-01 → SCR-01 setup: choose a 4-digit PIN, enter it again, then
/// Lock turns on. Pops true when the PIN was saved; back cancels and Lock stays off.
class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key, required this.lock});

  final LockService lock;
  static const pinLength = 4;
  static const messageKey = ValueKey('lock.setup.message');

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  String _pin = '';
  String? _first;
  bool _mismatch = false;
  bool _saving = false;

  Future<void> _digit(int d) async {
    if (_saving || _pin.length >= PinSetupScreen.pinLength) return;
    setState(() {
      _pin += '$d';
      _mismatch = false;
    });
    if (_pin.length < PinSetupScreen.pinLength) return;
    if (_first == null) {
      setState(() {
        _first = _pin;
        _pin = '';
      });
      return;
    }
    if (_pin != _first) {
      setState(() {
        _first = null;
        _pin = '';
        _mismatch = true;
      });
      return;
    }
    _saving = true;
    await widget.lock.setPin(_pin);
    if (mounted) Navigator.of(context).pop(true);
  }

  void _delete() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const fg = Colors.white;
    final message = _mismatch
        ? l10n.lockPinMismatch
        : _first == null
        ? l10n.lockNewPin
        : l10n.lockConfirmPin;
    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme
            .apply(bodyColor: fg, displayColor: fg),
      ),
      child: Scaffold(
        backgroundColor: Brand.navy,
        appBar: AppBar(
          backgroundColor: Brand.navy,
          foregroundColor: fg,
          elevation: 0,
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: box.maxHeight,
                  minWidth: box.maxWidth,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        message,
                        key: PinSetupScreen.messageKey,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(height: 16),
                    PinDots(
                      length: PinSetupScreen.pinLength,
                      filled: _pin.length,
                    ),
                    const SizedBox(height: 24),
                    PinKeypad(
                      enabled: !_saving,
                      onDigit: _digit,
                      onDelete: _delete,
                      deleteLabel: MaterialLocalizations.of(context)
                          .deleteButtonTooltip,
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
