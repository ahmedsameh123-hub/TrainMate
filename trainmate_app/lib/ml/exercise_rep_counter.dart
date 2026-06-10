import 'dart:math' as math;

import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// Pixel coordinates for MediaPipe indices 0..32 (same as [PoseLandmarkType.values] order).
class LandmarkPixelGrid {
  LandmarkPixelGrid(this.width, this.height);

  final double width;
  final double height;
  final List<List<double>?> pts = List.filled(33, null);

  void fromPose(Pose pose) {
    for (var i = 0; i < 33; i++) {
      final t = PoseLandmarkType.values[i];
      final lm = pose.landmarks[t];
      if (lm != null) {
        // ML Kit already returns landmark coordinates in image pixels.
        pts[i] = [lm.x, lm.y];
      } else {
        pts[i] = null;
      }
    }
  }

  /// Same formula as [PoseModule2.find_angle].
  double findAngle(int p1, int p2, int p3) {
    final a = pts[p1];
    final b = pts[p2];
    final c = pts[p3];
    if (a == null || b == null || c == null) return -1;
    var angle =
        (math.atan2(c[1] - b[1], c[0] - b[0]) -
            math.atan2(a[1] - b[1], a[0] - b[0])) *
        180 /
        math.pi;
    if (angle < 0) angle += 360;
    return angle;
  }

  bool handsJoined({double threshold = 30}) {
    final lw = pts[15];
    final rw = pts[16];
    if (lw == null || rw == null) return false;
    final d = math.sqrt(
      math.pow(lw[0] - rw[0], 2) + math.pow(lw[1] - rw[1], 2),
    );
    return d < threshold;
  }
}

/// Mutable stages/counters for demo-style rep logic.
class RepCounterState {
  String? stagePush;
  String? stageSquat;
  String? stageRightCurl;
  String? stageLeftCurl;
  String? stagePress;
  int pushUps = 0;
  int squats = 0;
  int bicepCurls = 0;
  int shoulderPresses = 0;
}

/// Updates counters from [grid] for a given classifier label (as in Python demo).
void updateRepsForLabel(
  String label,
  LandmarkPixelGrid grid,
  RepCounterState s,
) {
  final key = label.trim().toLowerCase();
  if (grid.handsJoined()) return;

  if (key.contains('push')) {
    _pushUp(grid, s);
  } else if (key.contains('squat')) {
    _squat(grid, s);
  } else if (key.contains('bicep') || key.contains('curl')) {
    _bicepCurl(grid, s);
  } else if (key.contains('shoulder') && key.contains('press')) {
    _shoulderPress(grid, s);
  }
}

void _pushUp(LandmarkPixelGrid g, RepCounterState s) {
  final leftArm = g.findAngle(11, 13, 15);
  if (leftArm < 0) return;
  if (leftArm < 220) s.stagePush = 'down';
  if (leftArm > 240 && s.stagePush == 'down') {
    s.stagePush = 'up';
    s.pushUps++;
  }
}

void _squat(LandmarkPixelGrid g, RepCounterState s) {
  final ra = g.findAngle(24, 26, 28);
  final la = g.findAngle(23, 25, 27);
  if (ra < 0 || la < 0) return;
  if (ra > 160 && la < 220) s.stageSquat = 'down';
  if (ra < 140 && la > 210 && s.stageSquat == 'down') {
    s.stageSquat = 'up';
    s.squats++;
  }
}

void _bicepCurl(LandmarkPixelGrid g, RepCounterState s) {
  final ra = g.findAngle(12, 14, 16);
  final la = g.findAngle(11, 13, 15);
  if (ra < 0 || la < 0) return;
  if (ra > 160 && ra < 200) s.stageRightCurl = 'down';
  if (la < 200 && la > 140) s.stageLeftCurl = 'down';
  if (s.stageRightCurl == 'down' &&
      (ra > 310 || ra < 60) &&
      (la > 310 || la < 60) &&
      s.stageLeftCurl == 'down') {
    s.stageRightCurl = 'up';
    s.stageLeftCurl = 'up';
    s.bicepCurls++;
  }
}

void _shoulderPress(LandmarkPixelGrid g, RepCounterState s) {
  final ra = g.findAngle(12, 14, 16);
  final la = g.findAngle(11, 13, 15);
  if (ra < 0 || la < 0) return;
  if (ra > 280 && la < 80) s.stagePress = 'down';
  if (ra < 240 && la > 120 && s.stagePress == 'down') {
    s.stagePress = 'up';
    s.shoulderPresses++;
  }
}

int totalRepsForLabel(RepCounterState s, String label) {
  final k = label.toLowerCase();
  if (k.contains('push')) return s.pushUps;
  if (k.contains('squat')) return s.squats;
  if (k.contains('bicep') || k.contains('curl') || k.contains('barbell')) {
    return s.bicepCurls;
  }
  if (k.contains('shoulder')) return s.shoulderPresses;
  return s.pushUps + s.squats + s.bicepCurls + s.shoulderPresses;
}
