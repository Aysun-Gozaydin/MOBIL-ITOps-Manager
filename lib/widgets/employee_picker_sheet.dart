import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_haptics.dart';
import '../core/text_search.dart';
import '../models/employee.dart';
import 'app_sheet.dart';
import 'initials_avatar.dart';
import 'module_badge.dart';
import 'search_picker.dart';

/// Aktif çalışan seçtirir: zimmette cihazı alacak kişi (FR-24, FR-27), kullanıcılarda hesap açılacak
/// kişi (FR-52). [load] bir kez çağrılır, arama telefonda yapılır.
/// Devirde cihazın şimdiki sahibi ([holderId]) seçilemez.
Future<EmployeeOption?> showEmployeePicker(
  BuildContext context, {
  required Future<List<EmployeeOption>> Function() load,
  int? holderId,
  String emptyText = 'Aktif çalışan yok',
  AppModule module = AppModule.assignments,
}) => showAppSheet<EmployeeOption>(
  context: context,
  title: 'Çalışan seç',
  builder: (context) => SearchPicker<EmployeeOption>(
    searchHint: 'Çalışan ara…',
    searchHelper: 'Ad, birim veya unvan',
    load: (_) => load(),
    matches: (person, query) => foldForSearch(
      '${person.fullName} ${person.departmentName} ${person.jobTitle ?? ''}',
    ).contains(foldForSearch(query)),
    emptyText: (query) =>
        query.isEmpty ? emptyText : 'Aramanızla eşleşen çalışan yok',
    rowOf: (person) {
      final isHolder = person.id == holderId;
      return ListTile(
        contentPadding: EdgeInsets.zero,
        enabled: !isHolder,
        // Ad yanında yazıyor; ekran okuyucu iki kez okumasın.
        leading: ExcludeSemantics(
          child: DisabledFade(
            isDisabled: isHolder,
            child: InitialsAvatar(name: person.fullName, module: module),
          ),
        ),
        title: Text(person.fullName),
        subtitle: Text(
          [
            [person.departmentName, ?person.jobTitle].join(' · '),
            if (isHolder) 'Cihaz zaten bu çalışanda',
          ].join('\n'),
        ),
        onTap: () {
          AppHaptics.selection();
          Navigator.pop(context, person);
        },
      );
    },
  ),
);
