import 'package:flutter/material.dart';

import '../core/app_icons.dart';
import '../core/formatters.dart';

/// Takvimden seçilen tarih alanı; zorunlu değilse temizlenebilir.
class DateField extends FormField<DateTime> {
  DateField({
    super.key,
    required String label,
    required ValueChanged<DateTime?> onChanged,
    super.initialValue,
    super.validator,
    bool isRequired = false,
    DateTime? firstDate,
    String? serverError,
  }) : super(
         // Tarih seçilince eski hata kalkar.
         autovalidateMode: AutovalidateMode.onUserInteraction,
         builder: (field) {
           final value = field.value;
           void change(DateTime? date) {
             field.didChange(date);
             onChanged(date);
           }

           Future<void> pick() async {
             final picked = await showDatePicker(
               context: field.context,
               // Sınır varsa takvim o günden açılır.
               initialDate: value ?? firstDate ?? DateTime.now(),
               firstDate: firstDate ?? DateTime(1990),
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
                   labelText: isRequired ? '$label *' : label,
                   errorText: field.errorText ?? serverError,
                   errorMaxLines: 4,
                   suffixIcon: value == null || isRequired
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
