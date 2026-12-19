part of 'item_editor.dart';

/// Borderless input inside a radius-18 well, as in [ExpressiveTextField].
InputDecoration _wellDecoration(BuildContext context, String hint) => InputDecoration(
  hintText: hint,
  hintStyle: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant.withValues(alpha: .55)),
  filled: false,
  isDense: true,
  counterText: '',
  errorMaxLines: 3,
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
  border: InputBorder.none,
  enabledBorder: InputBorder.none,
  disabledBorder: InputBorder.none,
  focusedBorder: InputBorder.none,
  errorBorder: InputBorder.none,
  focusedErrorBorder: InputBorder.none,
);

/// Whole units, Material 3 Expressive: the count large in a stadium between
/// two 56 shaped buttons (minus in a cookie, plus on the primary colour in a
/// sunny) that squash and turn while held; +5 and +10 pills below. The
/// number stays typeable.
class _CountStepper extends StatelessWidget {
  const _CountStepper({required this.controller, required this.min, required this.enabled, required this.validator});
  final TextEditingController controller;
  final int min;
  final bool enabled;
  final FormFieldValidator<String> validator;

  void _step(int delta) {
    final next = ((int.tryParse(controller.text.trim()) ?? min) + delta).clamp(min, 999999);
    HapticFeedback.selectionClick();
    controller.text = '$next';
  }

  Widget _shapeButton({
    required IconData icon,
    required ExpressiveShape shape,
    required Color fill,
    required Color foreground,
    required String label,
    required VoidCallback? onTap,
  }) => Tooltip(
    message: label,
    child: Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: PressSpring(
        enabled: onTap != null,
        scale: .9,
        child: Material(
          type: MaterialType.transparency,
          child: InkResponse(
            onTap: tactileTap(onTap),
            enableFeedback: false,
            radius: 30,
            child: AnimatedOpacity(
              opacity: onTap == null ? .38 : 1,
              duration: const Duration(milliseconds: 160),
              child: ShapeIcon(icon: icon, shape: shape, size: 56, fill: fill, foreground: foreground, iconScale: .45),
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final scheme = context.colors;
      final value = int.tryParse(controller.text.trim());
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _shapeButton(
                icon: Icons.remove_rounded,
                shape: ExpressiveShape.cookie9,
                fill: scheme.secondaryContainer,
                foreground: scheme.onSecondaryContainer,
                label: 'Kurangi satu',
                onTap: enabled && (value ?? min) > min ? () => _step(-1) : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DecoratedBox(
                  decoration: ShapeDecoration(color: AppColors.card, shape: const StadiumBorder()),
                  child: TextFormField(
                    controller: controller,
                    enabled: enabled,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: validator,
                    style: context.text.headlineMedium?.copyWith(fontWeight: FontWeight.w800, fontFeatures: tabular),
                    decoration: _wellDecoration(
                      context,
                      'Jumlah',
                    ).copyWith(contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _shapeButton(
                icon: Icons.add_rounded,
                shape: ExpressiveShape.sunny8,
                fill: scheme.primary,
                foreground: scheme.onPrimary,
                label: 'Tambah satu',
                onTap: enabled ? () => _step(1) : null,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 8,
            children: [
              for (final step in const [5, 10])
                FilledButton.tonal(
                  onPressed: enabled ? () => _step(step) : null,
                  style: FilledButton.styleFrom(minimumSize: const Size(72, 40), visualDensity: VisualDensity.compact),
                  child: Text('+$step', style: const TextStyle(fontFeatures: tabular)),
                ),
            ],
          ),
        ],
      );
    },
  );
}
