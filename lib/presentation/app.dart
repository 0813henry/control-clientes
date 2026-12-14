import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'agenda/agenda_page.dart';
import 'ajustes/ajustes_page.dart';
import 'clientes/lista_clientes_page.dart';
import 'comun/app_scope.dart';
import 'finanzas/finanzas_page.dart';
import 'tareas/etiqueta_plazo.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Control de clientes',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
        locale: const Locale('es'),
        supportedLocales: const [Locale('es')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const _Inicio(),
      );
}

class _Inicio extends StatefulWidget {
  const _Inicio();
  @override
  State<_Inicio> createState() => _InicioState();
}

class _InicioState extends State<_Inicio> {
  int tab = 0;

  // Redibuja cada minuto: "vence en ..." y el contador de la Agenda dependen de la hora.
  late final Timer _reloj = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));

  @override
  void initState() {
    super.initState();
    _reloj;
  }

  @override
  void dispose() {
    _reloj.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final error = app.error;
    // Tareas vencidas o que vencen en menos de 24 h.
    final atencion = app.tareas
        .where((t) => const [EstadoPlazo.vencida, EstadoPlazo.urgente].contains(estadoPlazo(t, app.ahora)))
        .length;
    return Scaffold(
      body: Column(children: [
        if (error != null)
          MaterialBanner(
            backgroundColor: Colors.red.shade50,
            leading: const Icon(Icons.error_outline, color: Colors.red),
            content: Text(error),
            actions: const [SizedBox.shrink()],
          ),
        Expanded(
          child: IndexedStack(index: tab, children: const [
            ListaClientesPage(),
            AgendaPage(),
            FinanzasPage(),
            AjustesPage(),
          ]),
        ),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.people_outline), label: 'Clientes'),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: atencion > 0,
              label: Text('$atencion'),
              child: const Icon(Icons.event_note_outlined),
            ),
            label: 'Agenda',
          ),
          const NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined), label: 'Finanzas'),
          const NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Ajustes'),
        ],
      ),
    );
  }
}
