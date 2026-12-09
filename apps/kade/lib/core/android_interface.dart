import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

bool get isKadeAndroid =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

final androidInterfaceProvider = Provider<bool>((_) => isKadeAndroid);
