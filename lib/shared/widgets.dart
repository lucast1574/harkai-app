import 'package:flutter/material.dart';
import 'keyboard_exit.dart';

class PageHeading extends StatelessWidget {
  final String title, description;
  const PageHeading(this.title, this.description, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -.4,
          ),
        ),
        const SizedBox(height: 10),
        Text(description, style: Theme.of(context).textTheme.bodyMedium),
      ],
    ),
  );
}

class AppField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboard;
  final String? Function(String?)? validator;
  final bool obscure, readOnly, enabled;
  final String? hint;
  final TextCapitalization capitalization;
  final int lines;
  final int? maxLength;
  final Iterable<String>? autofillHints;
  const AppField({
    super.key,
    required this.label,
    required this.controller,
    this.keyboard,
    this.validator,
    this.obscure = false,
    this.readOnly = false,
    this.enabled = true,
    this.hint,
    this.capitalization = TextCapitalization.none,
    this.lines = 1,
    this.maxLength,
    this.autofillHints,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: KeyboardExit(
      enabled: enabled && !readOnly,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        alignLabelWithHint: lines > 1,
      ),
      builder: (focus, decoration) => TextFormField(
        focusNode: focus,
        enabled: enabled,
        textCapitalization: capitalization,
        controller: controller,
        onTapOutside: (_) => focus.unfocus(),
        textInputAction: lines > 1
            ? TextInputAction.newline
            : TextInputAction.done,
        decoration: decoration,
        obscureText: obscure,
        keyboardType: keyboard ?? (lines > 1 ? TextInputType.multiline : null),
        validator: validator,
        maxLines: lines,
        maxLength: maxLength,
        readOnly: readOnly,
        autofillHints: autofillHints,
      ),
    ),
  );
}

class MessageCard extends StatelessWidget {
  final String message;
  final bool error;
  final VoidCallback? onRetry;
  const MessageCard(
    this.message, {
    super.key,
    this.error = false,
    this.onRetry,
  });
  @override
  Widget build(BuildContext context) => Card(
    color: error
        ? Theme.of(context).colorScheme.errorContainer
        : Theme.of(context).colorScheme.primaryContainer,
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    ),
  );
}

class VerificationBadge extends StatelessWidget {
  final bool verified;
  const VerificationBadge(this.verified, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: verified ? const Color(0xffdff4e4) : const Color(0xffffefd3),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Text(
      verified ? 'Confirmado por la comunidad' : 'No verificado',
      style: TextStyle(
        fontSize: 11,
        color: verified ? const Color(0xff287440) : const Color(0xff815a23),
      ),
    ),
  );
}
