import 'package:flutter/material.dart';

/// A distracting app the user can choose to block during a focus session.
///
/// Enforcement happens natively on Android (see `AppBlockerService.kt` + the
/// `AppBlocker` channel): a foreground service watches the current app and
/// overlays any whose package is in [packages]. [packages] lists every known
/// Android package id for the app (some ship under more than one).
class BlockableApp {
  const BlockableApp(this.id, this.name, this.icon, this.packages);

  final String id;
  final String name;
  final IconData icon;
  final List<String> packages;

  static const List<BlockableApp> common = <BlockableApp>[
    BlockableApp('instagram', 'Instagram', Icons.camera_alt_outlined,
        <String>['com.instagram.android']),
    BlockableApp('youtube', 'YouTube', Icons.smart_display_outlined,
        <String>['com.google.android.youtube']),
    BlockableApp('tiktok', 'TikTok', Icons.music_note_outlined,
        <String>['com.zhiliaoapp.musically', 'com.ss.android.ugc.trill']),
    BlockableApp('facebook', 'Facebook', Icons.facebook_outlined,
        <String>['com.facebook.katana', 'com.facebook.lite']),
    BlockableApp('x', 'X / Twitter', Icons.alternate_email_rounded,
        <String>['com.twitter.android']),
    BlockableApp('snapchat', 'Snapchat', Icons.chat_bubble_outline_rounded,
        <String>['com.snapchat.android']),
    BlockableApp('reddit', 'Reddit', Icons.forum_outlined,
        <String>['com.reddit.frontpage']),
    BlockableApp('whatsapp', 'WhatsApp', Icons.message_outlined,
        <String>['com.whatsapp']),
  ];

  /// All package ids for the given selected app [ids], flattened.
  static List<String> packagesFor(Set<String> ids) => <String>[
        for (final BlockableApp app in common)
          if (ids.contains(app.id)) ...app.packages,
      ];
}
