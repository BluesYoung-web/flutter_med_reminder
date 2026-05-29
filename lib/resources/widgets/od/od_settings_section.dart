import 'package:flutter/material.dart';
import '/bootstrap/extensions.dart';
import '/config/design.dart';
import '/resources/themes/app_colors.dart';

class OdSettingsSection extends StatelessWidget {
  const OdSettingsSection({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Text(
            title,
            style: TextStyle(
              fontSize: OdFontSize.caption,
              fontWeight: FontWeight.w600,
              color: context.color.muted,
              letterSpacing: 0.3,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: context.color.general.background,
            borderRadius: BorderRadius.circular(OdRadius.card),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}

enum OdSettingsIconTone { green, blue, yellow, red }

class OdSettingsTile extends StatelessWidget {
  const OdSettingsTile({
    super.key,
    required this.icon,
    required this.title,
    this.value,
    this.iconTone = OdSettingsIconTone.green,
    required this.onTap,
    this.showDivider = true,
  });

  final IconData icon;
  final String title;
  final String? value;
  final OdSettingsIconTone iconTone;
  final VoidCallback onTap;
  final bool showDivider;

  Color _iconBg(BuildContext context) {
    switch (iconTone) {
      case OdSettingsIconTone.green:
        return context.color.success.withValues(alpha: 0.12);
      case OdSettingsIconTone.blue:
        return context.color.info.withValues(alpha: 0.12);
      case OdSettingsIconTone.yellow:
        return context.color.warning.withValues(alpha: 0.12);
      case OdSettingsIconTone.red:
        return context.color.danger.withValues(alpha: 0.12);
    }
  }

  Color _iconFg(BuildContext context) {
    switch (iconTone) {
      case OdSettingsIconTone.green:
        return context.color.success;
      case OdSettingsIconTone.blue:
        return context.color.info;
      case OdSettingsIconTone.yellow:
        return context.color.warning;
      case OdSettingsIconTone.red:
        return context.color.danger;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _iconBg(context),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 20, color: _iconFg(context)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: OdFontSize.body,
                        fontWeight: FontWeight.w500,
                        color: context.color.general.content,
                      ),
                    ),
                  ),
                  if (value != null) ...[
                    Text(
                      value!,
                      style: TextStyle(fontSize: OdFontSize.caption, color: context.color.muted),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Icon(Icons.chevron_right, size: 20, color: context.color.muted),
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          Divider(height: 1, thickness: 1, color: context.color.border),
      ],
    );
  }
}
