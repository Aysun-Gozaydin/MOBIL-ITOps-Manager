import 'package:flutter/material.dart';

import '../core/app_icons.dart';
import '../core/formatters.dart';

/// Takvimden seçilen, temizlenebilen tarih alanı.
class DateField extends FormField<DateTime> {
  DateField({
    super.key,
    required String label,
    required ValueChanged<DateTime?> onChanged,
    super.initialValue,
    super.validator,
  }) : super(
         builder: (field) {
           final value = field.value;
           void change(DateTime? date) {
             field.didChange(date);
             onChanged(date);
           }

           Future<void> pick() async {
             final picked = await showDatePicker(
               context: field.context,
               initialDate: value ?? DateTime.now(),
               firstDate: DateTime(1990),
               lastDate: DateTime(2100),
             );
             if (picked != null) change(picked);
           }

           return Semantics(
             button: true,
             child: InkWell(
               onTap: pick,
               child: InputDecorator(
                 isEmpty: value == null,
                 decoration: InputDecoration(
                   labelText: label,
                   errorText: field.errorText,
                   errorMaxLines: 4,
                   suffixIcon: value == null
                       ? const Icon(AppIcons.calendarToday)
                       : IconButton(
                           tooltip: '$label tarihini temizle',
                           icon: const Icon(AppIcons.close),
                           onPressed: () => change(null),
                         ),
                 ),
                 child: value == null ? null : Text(formatDate(value)),
               ),
             ),
           );
         },
       );
}
