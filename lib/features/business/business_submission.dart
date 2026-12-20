import 'package:flutter/material.dart';

class BusinessSummary extends StatelessWidget {
  final String name, description, kind, address;
  const BusinessSummary({
    super.key,
    required this.name,
    required this.description,
    required this.kind,
    required this.address,
  });
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Así te conocerán',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 16),
          Text(name, style: Theme.of(context).textTheme.headlineSmall),
          Text(kind),
          const SizedBox(height: 12),
          Text(description),
          if (address.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(address),
            ),
        ],
      ),
    ),
  );
}

class BusinessSubmission extends StatelessWidget {
  final String name;
  final bool creating;
  const BusinessSubmission({
    super.key,
    required this.name,
    this.creating = false,
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(creating ? 'Negocio enviado' : 'Cambios enviados'),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: Icon(Icons.check_circle_outline, size: 56),
          ),
          const SizedBox(height: 24),
          Text(
            creating ? 'Ya recibimos tu negocio' : 'Ya recibimos tus cambios',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 12),
          Text(
            creating
                ? '$name está en revisión.'
                : 'Los cambios de $name están en revisión.',
          ),
          const SizedBox(height: 24),
          Text(
            creating
                ? 'Si lo aprobamos, podrás hacer el pago único para publicarlo en el mapa desde Mis negocios.'
                : 'Los cambios aprobados aparecerán en el mapa si tu negocio tiene acceso vigente.',
          ),
          const SizedBox(height: 32),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Volver a mis negocios'),
          ),
        ],
      ),
    ),
  );
}
