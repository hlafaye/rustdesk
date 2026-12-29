// HorizonDesk — l'ouverture commune des applications Horizon : l'anneau se trace, le casque
// et le nom arrivent, Horizon signe en bas. Deux secondes, puis elle se retire.
//
// Transposée de `scripts/modeles/Ouverture.tsx` (dépôt Horizon) : mêmes durées, mêmes courbes.
//
// ⛔ Elle ne doit JAMAIS retarder une assistance :
// - posée PAR-DESSUS l'écran d'accueil, qui démarre dessous sans l'attendre ;
// - un doigt posé, ou une assistance en cours (`Ouverture.retirer`), la retire aussitôt ;
// - une minuterie la retire même si l'animation ne tourne pas ;
// - une fois par démarrage de l'application, jamais au retour au premier plan.
// Elle ne vit que dans HomePage : HorizonShareActivity et la demande de partage n'y passent pas.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

const _vert = Color(0xFF2EC4A6);
const _fond = Color(0xFF0A0B0D);
const _duree = 2000;
const _dureeCalme = 1150;

class Ouverture extends StatefulWidget {
  const Ouverture({Key? key}) : super(key: key);

  static final ValueNotifier<bool> _finie = ValueNotifier(false);

  /// Retire l'ouverture tout de suite, et pour de bon.
  static void retirer() => _finie.value = true;

  @visibleForTesting
  static void remettre() => _finie.value = false;

  @override
  State<Ouverture> createState() => _OuvertureState();
}

class _OuvertureState extends State<Ouverture> with SingleTickerProviderStateMixin {
  // `preserve` : sinon Flutter joue tout en accéléré quand les animations sont coupées.
  late final AnimationController _temps;
  Timer? _filet;
  bool _calme = false;

  @override
  void initState() {
    super.initState();
    _temps = AnimationController(vsync: this, animationBehavior: AnimationBehavior.preserve);
    if (Ouverture._finie.value) return;
    Ouverture._finie.addListener(_arreter);
    _filet = Timer(const Duration(milliseconds: _duree + 400), Ouverture.retirer);
    _temps.addStatusListener((s) {
      if (s == AnimationStatus.completed) Ouverture.retirer();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Ouverture._finie.value || _temps.isAnimating) return;
    _calme = MediaQuery.of(context).disableAnimations;
    _temps.duration = Duration(milliseconds: _calme ? _dureeCalme : _duree);
    _temps.forward();
  }

  void _arreter() {
    if (!Ouverture._finie.value) return;
    _filet?.cancel();
    _temps.stop();
  }

  @override
  void dispose() {
    Ouverture._finie.removeListener(_arreter);
    _filet?.cancel();
    _temps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: Ouverture._finie,
      builder: (context, finie, _) {
        if (finie) return const SizedBox.shrink();
        return ExcludeSemantics(
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (_) => Ouverture.retirer(),
            child: AnimatedBuilder(animation: _temps, builder: _scene),
          ),
        );
      },
    );
  }

  Widget _scene(BuildContext context, Widget? _) {
    final ms = _temps.value * (_calme ? _dureeCalme : _duree);
    // « Animations coupées » : une image fixe, puis un simple fondu.
    double t(double debut, double duree, double Function(double) courbe) =>
        _calme ? 1 : courbe(((ms - debut) / duree).clamp(0.0, 1.0));

    final point = t(50, 300, _sortieDouce);
    final angle = 270 * t(220, 730, _entreeSortie);
    final signe = t(500, 550, _sortieDouce);
    final nom = t(620, 600, _sortieDouce);
    final bas = t(900, 500, _sortieDouce);
    final sortie = 1 - ((ms - (_calme ? 900 : _duree - 250)) / 250).clamp(0.0, 1.0);

    return Opacity(
      opacity: sortie,
      child: ColoredBox(
        color: _fond,
        child: LayoutBuilder(builder: (context, c) {
          final d = (c.biggest.shortestSide * 0.36).clamp(150.0, 240.0);
          return Stack(children: [
            Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                  width: d,
                  height: d,
                  child: CustomPaint(
                    painter: _Anneau(angle),
                    child: Stack(alignment: Alignment.center, children: [
                      // Le point ne part qu'une fois le casque opaque : en fondu croisé, il pâlirait.
                      Opacity(
                        opacity: 1 - ((signe - 0.45) / 0.3).clamp(0.0, 1.0),
                        child: Transform.scale(
                          scale: point,
                          child: Container(
                            width: d * 0.2,
                            height: d * 0.2,
                            decoration: const BoxDecoration(color: _vert, shape: BoxShape.circle),
                          ),
                        ),
                      ),
                      Opacity(
                        opacity: (signe / 0.45).clamp(0.0, 1.0),
                        child: Transform.scale(
                          scale: 0.5 + 0.5 * signe,
                          child: _image('hz_signe', d * 72 / 102, d * 72 / 102),
                        ),
                      ),
                    ]),
                  ),
                ),
                SizedBox(height: d * 0.26),
                Opacity(
                  opacity: nom,
                  child: Transform.translate(
                    offset: Offset(0, 9 * (1 - nom)),
                    child: _image('hz_nom', d * 1.6, d * 0.17),
                  ),
                ),
              ]),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 52,
              child: Center(child: Opacity(opacity: bas * 0.9, child: _image('hz_horizon', 150, 24))),
            ),
          ]);
        }),
      ),
    );
  }

  Widget _image(String nom, double largeur, double hauteur) => Image.asset(
        'assets/$nom.png',
        width: largeur,
        height: hauteur,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => SizedBox(width: largeur, height: hauteur),
      );
}

double _sortieDouce(double x) => 1 - math.pow(1 - x, 4).toDouble();
double _entreeSortie(double x) =>
    x < 0.5 ? 4 * x * x * x : 1 - math.pow(2 * (1 - x), 3).toDouble() / 2;

/// L'anneau ouvert : il part du haut et tourne vers la gauche, sur trois quarts de tour.
class _Anneau extends CustomPainter {
  final double angle;
  const _Anneau(this.angle);

  @override
  void paint(Canvas canvas, Size size) {
    if (angle <= 0) return;
    final trait = size.width * 10 / 102;
    canvas.drawArc(
      (Offset.zero & size).deflate(trait / 2),
      -math.pi / 2,
      -angle * math.pi / 180,
      false,
      Paint()
        ..color = _vert
        ..style = PaintingStyle.stroke
        ..strokeWidth = trait,
    );
  }

  @override
  bool shouldRepaint(_Anneau ancien) => ancien.angle != angle;
}
