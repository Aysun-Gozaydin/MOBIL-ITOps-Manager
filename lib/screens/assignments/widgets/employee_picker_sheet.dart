import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_haptics.dart';
import '../../../core/text_search.dart';
import '../../../models/employee.dart';
import '../../../repositories/employee_repository.dart';
import '../../../widgets/app_sheet.dart';
import '../../../widgets/initials_avatar.dart';
import '../../../widgets/search_picker.dart';

/// Cihazın verileceği aktif çalışanı seçtirir (FR-24, FR-27). Liste bir kez istenir, arama telefonda
/// yapılır. Devirde cihazın şimdiki sahibi ([holderId]) seçilemez.
Future<EmployeeOption?> showEmployeePicker(
  BuildContext context, {
  required EmployeeRepository repository,
  int? holderId,
}) => showAppSheet<EmployeeOption>(
  context: context,
  title: 'Çalışan seç',
  builder: (context) => SearchPicker<EmployeeOption>(
    searchHint: 'Çalışan ara…',
    searchHelper: 'Ad, birim veya unvan',
    load: (_) => repository.fetchActive(),
    matches: (person, query) => foldForSearch(
      '${person.fullName} ${person.departmentName} ${person.jobTitle ?? ''}',
    ).contains(foldForSearch(query)),
    emptyText: (query) =>
        query.isEmpty ? 'Aktif çalışan yok' : 'Aramanızla eşleşen çalışan yok',
    rowOf: (person) {
      final isHolder = person.id == holderId;
      return ListTile(
        contentPadding: EdgeInsets.zero,
        enabled: !isHolder,
        // Ad yanında yazıyor; ekran okuyucu iki kez okumasın.
        leading: ExcludeSemantics(
          child: InitialsAvatar(
            name: person.fullName,
            module: AppModule.assignments,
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
