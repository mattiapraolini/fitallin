import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class CalendarButton extends StatefulWidget {
  final Function(DateTime) onDateSelected;

  const CalendarButton({super.key, required this.onDateSelected});

  @override
  State<CalendarButton> createState() => _CalendarButtonState();
}

class _CalendarButtonState extends State<CalendarButton> {
  DateTime selectedDate = DateTime.now();

  Future<void> _selectDate(BuildContext context) async {
    final theme = Theme.of(context);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),

      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            // Sfondo dialogo
            dialogBackgroundColor: theme.cardTheme.color, // card color scuro
            colorScheme: ColorScheme.dark(
              primary: theme.primaryColor,       // giallo selezione
              onPrimary: Colors.black,           // testo sopra selezione gialla
              surface: theme.cardTheme.color!,   // sfondo calendario
              onSurface: const Color(0xFFF5F1D0), // testo giorni non selezionati chiaro
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: theme.primaryColor, // OK/ANNULLA giallo
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
      widget.onDateSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 10.0),
          child: IconButton(
            icon: const Icon(Icons.calendar_month, size: 30),
            color: Theme.of(context).primaryColor,
            onPressed: () => _selectDate(context),
          ),
        ),
      ],
    );
  }
}
