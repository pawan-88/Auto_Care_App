import 'package:flutter/material.dart';
import '../services/api_service.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _vehicleType;
  DateTime? _selectedDate;
  String? _timeSlot;
  final TextEditingController _notesController = TextEditingController();
  bool _loading = false;

  List<String> _vehicleOptions = ["car", "bike"];
  List<String> _timeSlots = [
    "05:00 AM",
    "06:00 AM",
    "07:00 AM",
    "08:00 AM",
    "09:00 AM",
    "10:00 AM",
    "11:00 AM",
    "12:00 PM",
    "01:00 PM",
    "02:00 PM",
    "03:00 PM",
    "04:00 PM",
    "05:00 PM",
    "06:00 PM",
    "07:00 PM",
    "08:00 PM",
    "09:00 PM",
    "10:00 PM",
    "11:00 PM",
    "12:00 PM",
  ];

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(Duration(days: 30)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _submitBooking() async {
    if (!_formKey.currentState!.validate() || _selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please fill all required fields")),
      );
      return;
    }

    setState(() => _loading = true);

    final bookingData = {
      "vehicle_type": _vehicleType,
      "date": _selectedDate!.toIso8601String().split("T")[0],
      "time_slot": _timeSlot,
      "notes": _notesController.text,
    };

    try {
      final response = await ApiService.createBooking(bookingData);
      setState(() => _loading = false);

      if (response.containsKey("id")) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Booking successful!")));
        // Clear form
        setState(() {
          _vehicleType = null;
          _selectedDate = null;
          _timeSlot = null;
          _notesController.clear();
        });
      } else if (response.containsKey("detail")) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(response["detail"])));
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Booking failed, try again")));
      }
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: ${e.toString()}")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Book Wash Service")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              DropdownButtonFormField<String>(
                value: _vehicleType,
                hint: Text("Select Vehicle Type"),
                items: _vehicleOptions
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (val) => setState(() => _vehicleType = val),
                validator: (val) => val == null ? "Required" : null,
              ),
              SizedBox(height: 16),
              ListTile(
                title: Text(
                  _selectedDate == null
                      ? "Pick Service Date"
                      : _selectedDate!.toLocal().toString().split(" ")[0],
                ),
                trailing: Icon(Icons.calendar_today),
                onTap: _pickDate,
              ),
              SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _timeSlot,
                hint: Text("Select Time Slot"),
                items: _timeSlots
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (val) => setState(() => _timeSlot = val),
                validator: (val) => val == null ? "Required" : null,
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                decoration: InputDecoration(labelText: "Notes (optional)"),
                maxLines: 3,
              ),
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loading ? null : _submitBooking,
                child: _loading
                    ? CircularProgressIndicator()
                    : Text("Book Now"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
