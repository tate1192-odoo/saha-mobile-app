import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const SahaApp());
}

class SahaApp extends StatelessWidget {
  const SahaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Saha',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: .fromSeed(seedColor: const Color(0xFF0F766E)),
      ),
      home: const SahaHome(),
    );
  }
}

class SahaHome extends StatelessWidget {
  const SahaHome({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Saha')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: .min,
            children: [
              Text('Saha', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(
                'Softteknik saha operasyon',
                style: theme.textTheme.bodyMedium,
                textAlign: .center,
              ),
              const SizedBox(height: 24),
              Text(
                'İskelet hazır. Sıradaki adım: Odoo oturumu ile giriş.',
                style: theme.textTheme.bodySmall,
                textAlign: .center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
