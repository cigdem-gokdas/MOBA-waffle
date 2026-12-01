import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show EdgeInsets;

import 'package:flame/components.dart';
import 'package:flame/game.dart';

import '../data/ingredient_catalog.dart';
import '../domain/models/customer_state.dart';
import '../domain/models/ingredient.dart';
import '../domain/models/run_stats.dart';
import '../domain/session/game_session.dart';
import '../l10n/strings_tr.dart';
import 'components/batter_bowl.dart';
import 'components/coin_hud.dart';
import 'components/customer_slot.dart';
import 'components/cutting_board.dart';
import 'components/drink_button.dart';
import 'components/feedback_fx.dart';
import 'components/ingredient_bin.dart';
import 'components/pause_button.dart';
import 'components/prep_countdown.dart';
import 'components/sauce_bottle.dart';
import 'components/serve_button.dart';
import 'components/session_timer_hud.dart';
import 'components/shop_background.dart';
import 'components/shop_counter.dart';
import 'components/trash_button.dart';
import 'components/waffle_machine.dart';
import 'layout.dart';

/// Flame view of a [GameSession]. The session is the single authority:
/// every frame `update(dt)` ticks it, then components read its state.
class WaffleGame extends FlameGame {
  WaffleGame({
    Set<String>? unlockedIds,
    Random? random,
    GameSession? session,
    this.onSessionEnded,
    this.loadSprites = true,
  }) : session =
           session ??
           GameSession(
             unlockedIds: unlockedIds ?? IngredientCatalog.defaultUnlockedIds,
             random: random ?? Random(),
           ),
       super(world: World(), camera: CameraComponent()) {
    // Backgrounding is handled by the hosting screen (pauseGame + panel);
    // Flame's own pause-then-auto-resume must not interfere (design §11).
    pauseWhenBackgrounded = false;
  }

  final GameSession session;
  final void Function(RunStats stats)? onSessionEnded;

  /// Tests pass false to skip image loading (components draw placeholders).
  final bool loadSprites;

  late final CuttingBoard board;
  late final WaffleMachine machine;
  final Map<String, Sprite?> _spriteCache = {};

  @override
  Color backgroundColor() => const Color(0xFF2B1A0E);

  /// Part of the world that is on screen, in world (= core frame) units. The
  /// camera keeps a fixed 900 height; wider screens show extra wall/counter on
  /// both sides of the centered 1600x900 core, taller ones extra above/below.
  Rect visibleRect = const Rect.fromLTWH(0, 0, Layout.width, Layout.height);

  /// Device safe-area insets in logical points (set by the hosting screen).
  EdgeInsets safeInsets = EdgeInsets.zero;

  double _zoom = 1;

  /// Offset the HUD must move by so it clears notches / cutouts (zero when the
  /// extra width of the screen already covers them).
  Offset get hudShift {
    final z = _zoom <= 0 ? 1.0 : _zoom;
    final left = max(0.0, safeInsets.left / z - (0 - visibleRect.left));
    final top = max(0.0, safeInsets.top / z - (0 - visibleRect.top));
    return Offset(left, top);
  }

  /// Same, for the right edge (negative x shift).
  double get hudShiftRight => max(
    0.0,
    safeInsets.right / (_zoom <= 0 ? 1.0 : _zoom) -
        (visibleRect.right - Layout.width),
  );

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (size.x <= 0 || size.y <= 0) return;
    _zoom = min(size.x / Layout.width, size.y / Layout.height);
    final visW = size.x / _zoom, visH = size.y / _zoom;
    visibleRect = Rect.fromLTWH(
      (Layout.width - visW) / 2,
      (Layout.height - visH) / 2,
      visW,
      visH,
    );
    camera.viewfinder
      ..anchor = Anchor.topLeft
      ..zoom = _zoom
      ..position = Vector2(visibleRect.left, visibleRect.top);
  }

  @override
  Future<void> onLoad() async {
    images.prefix = '';
    final unlocked = session.unlockedIds;
    final items = IngredientCatalog.unlocked(unlocked);
    board = CuttingBoard();
    machine = WaffleMachine();

    world.addAll([
      ShopBackground(),
      ShopCounter(),
      FridgeGlass(),
      BatterBowl(),
      machine,
      board,
      TrashButton(),
      ServeButton(),
      PauseButton(),
      SessionTimerHud(),
      CoinHud(),
      PrepCountdown(),
      for (var i = 0; i < Layout.slotCount; i++) CustomerSlot(i),
    ]);

    // Locked ingredients get no component at all.
    final rects = Layout.tapRects(unlocked);
    for (final i in items) {
      final rect = rects[i.id]!;
      switch (i.category) {
        case IngredientCategory.fruit:
        case IngredientCategory.topping:
          world.add(IngredientBin(i, rect));
        case IngredientCategory.sauce:
          world.add(SauceBottle(i, rect));
        case IngredientCategory.drink:
          final station = switch (i.id) {
            'cay' => 'assets/images/drinks/station_cay.png',
            'kahve' => 'assets/images/drinks/station_kahve.png',
            _ => null,
          };
          world.add(DrinkButton(i, rect, spritePath: station));
      }
    }
  }

  Future<Sprite?> spriteFor(String path) async {
    if (!loadSprites) return null;
    if (_spriteCache.containsKey(path)) return _spriteCache[path];
    try {
      return _spriteCache[path] = Sprite(await images.load(path));
    } catch (_) {
      return _spriteCache[path] = null;
    }
  }

  /// Name of the Flutter overlay (pause / settings panel) shown while paused.
  static const String pauseOverlay = 'pause';

  bool get isPaused => session.paused;

  /// Freezes the run (session clock + engine) and shows the pause panel.
  /// No-op when already paused or the run has ended.
  void pauseGame() {
    if (session.paused || session.phase == SessionPhase.ended) return;
    session.paused = true;
    pauseEngine();
    // Headless games (tests) have no overlay builder registered.
    if (overlays.registeredOverlays.contains(pauseOverlay)) {
      overlays.add(pauseOverlay);
    }
  }

  /// Continues the run. Only ever called from the player's "Devam" tap.
  void resumeGame() {
    if (!session.paused) return;
    overlays.remove(pauseOverlay);
    session.paused = false;
    resumeEngine();
  }

  @override
  void update(double dt) {
    if (session.paused) return;
    session.tick(dt);
    _handleEvents();
    super.update(dt);
  }

  // ---- Commands from components (session decides, we show feedback) ----

  void tapMachine(FxShake src) => _feedback(session.tapMachine(), src);
  void tapIngredient(String id, FxShake src) =>
      _feedback(session.tapIngredient(id), src);
  void tapDrink(String id, FxShake src) => _feedback(session.tapDrink(id), src);
  void trash(FxShake src) => _feedback(session.trash(), src);
  void serve(FxShake src) => _feedback(session.serve(), src);
  void selectCustomer(int id, FxShake src) =>
      _feedback(session.selectCustomer(id), src);
  void fillBin(String id, FxShake src) => _feedback(session.fillBin(id), src);

  /// Tap on a customer or its ticket: opens a closed order, otherwise
  /// selects the customer for serving.
  void tapCustomer(int id, [FxShake? src]) {
    Customer? c;
    for (final x in session.customers) {
      if (x.id == id) c = x;
    }
    if (c == null) return;
    final r = c.isOpen ? session.selectCustomer(id) : session.openOrder(id);
    if (src != null) _feedback(r, src);
  }

  void _feedback(CommandResult r, FxShake src) {
    switch (r) {
      case CommandResult.notInService:
        return; // prep / ended: taps are ignored silently
      case CommandResult.accepted:
      case CommandResult.servedCorrect:
      case CommandResult.servedIncorrect:
        src.pulse();
      case CommandResult.machineBusy:
        src.shake();
        _hint(Tr.hintMachineBusy, src);
      case CommandResult.boardOccupied:
        src.shake();
        _hint(Tr.hintBoardBusy, src);
      case CommandResult.noWaffleOnBoard:
        src.shake();
        _hint(Tr.hintNeedWaffle, src);
      case CommandResult.noCustomerSelected:
        src.shake();
        _hint(Tr.hintNoCustomer, src);
      case CommandResult.alreadyAdded:
        src.shake();
      case CommandResult.nothingToClear:
      case CommandResult.orderNotOpen:
      case CommandResult.alreadyFilled:
      case CommandResult.notInPrep:
      case CommandResult.locked:
      case CommandResult.unknownIngredient:
      case CommandResult.wrongCategory:
      case CommandResult.noSuchCustomer:
        break;
    }
  }

  void _hint(String text, FxShake src) {
    final c = src.absoluteCenter;
    world.add(FloatingText(text, Offset(c.x, c.y - 20)));
  }

  void _handleEvents() {
    for (final e in session.drainEvents()) {
      switch (e) {
        case CustomerArrived():
          break;
        case CustomerServed(:final slot, :final reward):
          final at = Layout.ticketRect(slot).center;
          _mark(MarkKind.check, at);
          if (reward > 0) {
            world.add(CoinPopup(reward, Offset(at.dx, at.dy - 70)));
          }
        case CustomerLost(:final slot):
          _mark(MarkKind.cross, Layout.ticketRect(slot).center);
        case IncorrectServe():
          _mark(MarkKind.cross, Layout.board.center);
          board.shake();
        case SessionEnded(:final stats):
          onSessionEnded?.call(stats);
      }
    }
  }

  void _mark(MarkKind kind, Offset at) => world.add(FeedbackMark(kind, at));
}
