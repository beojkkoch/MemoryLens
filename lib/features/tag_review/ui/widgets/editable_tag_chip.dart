import 'package:flutter/material.dart';

import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';
import 'package:memorylens/features/tag_review/ui/widgets/tag_chip.dart';
import 'package:memorylens/theme/app_theme.dart';

/// A tag of the review that the person can correct (HU-17). A tap turns it
/// into a text field with its value (CA1); Enter or leaving the field
/// confirms it (CA2). Whether it is the one being edited is decided above,
/// so only one chip is edited at a time (CA5).
///
/// With [onRemove], the chip also has an «x» to take it off (HU-18, CA5).
/// With an empty [label] it is the field of a new tag (HU-18, CA1).
class EditableTagChip extends StatefulWidget {
  final String label;
  final bool editing;
  final VoidCallback onEdit;

  /// The text the person left in the field. Called once per edit, also when
  /// the chip stops being edited because another one was tapped, or leaves
  /// the screen, so what was typed is never lost.
  final ValueChanged<String> onSubmit;

  final VoidCallback? onRemove;

  const EditableTagChip({
    super.key,
    required this.label,
    required this.editing,
    required this.onEdit,
    required this.onSubmit,
    this.onRemove,
  });

  @override
  State<EditableTagChip> createState() {
    return _EditableTagChipState();
  }
}

class _EditableTagChipState extends State<EditableTagChip> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  /// Set once the text of this edit was handed over, so Enter and leaving
  /// the field do not confirm it twice.
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
    if (widget.editing) _startEditing();
  }

  @override
  void didUpdateWidget(EditableTagChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.editing && !oldWidget.editing) {
      _startEditing();
    } else if (!widget.editing && oldWidget.editing) {
      // Another chip was tapped: what was typed here is not lost.
      _submit();
    }
  }

  @override
  void dispose() {
    // Scrolled out of the screen, or the screen closed, while typing.
    if (widget.editing) _submit();
    _focus.removeListener(_onFocusChange);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// The field starts with the current value, all of it selected, so typing
  /// replaces it.
  void _startEditing() {
    _submitted = false;
    _controller.value = TextEditingValue(
      text: widget.label,
      selection: TextSelection(
        baseOffset: 0,
        extentOffset: widget.label.length,
      ),
    );
  }

  void _onFocusChange() {
    if (!_focus.hasFocus && widget.editing) _submit();
  }

  void _submit() {
    if (_submitted) return;
    _submitted = true;
    widget.onSubmit(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.editing) {
      final chip = Semantics(
        button: true,
        label: 'Editar etiqueta ${widget.label}',
        onTap: widget.onEdit,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: widget.onEdit,
          child: TagChip(label: widget.label),
        ),
      );
      final onRemove = widget.onRemove;
      if (onRemove == null) return chip;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          chip,
          Semantics(
            button: true,
            label: 'Eliminar etiqueta ${widget.label}',
            onTap: onRemove,
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onRemove,
              behavior: HitTestBehavior.opaque,
              child: const Padding(
                padding: EdgeInsets.all(6),
                child: Icon(
                  Icons.close,
                  size: 16,
                  color: AppColors.secondaryForeground,
                ),
              ),
            ),
          ),
        ],
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 80, maxWidth: 240),
      child: IntrinsicWidth(
        child: TextField(
          controller: _controller,
          focusNode: _focus,
          autofocus: true,
          maxLength: ReviewPhoto.maxTagLength,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          onTapOutside: (_) => _focus.unfocus(),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.secondaryForeground,
          ),
          decoration: InputDecoration(
            isDense: true,
            counterText: '',
            hintText: 'Etiqueta',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: const BorderSide(color: AppColors.primary),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
