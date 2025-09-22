import 'dart:async';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'home_screen.dart';

class OtpScreen extends StatefulWidget {
  final String mobileNumber;
  const OtpScreen({required this.mobileNumber, Key? key}) : super(key: key);

  @override
  _OtpScreenState createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();
  bool _loading = false;

  Timer? _timer;
  int _start = 60;
  bool _canResend = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    setState(() {
      _canResend = false;
      _start = 60;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_start == 0) {
        setState(() => _canResend = true);
        t.cancel();
      } else {
        setState(() => _start--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _resendOtp() async {
    if (!_canResend) return;
    setState(() => _loading = true);
    final res = await ApiService.sendOtp(widget.mobileNumber);
    setState(() => _loading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res["error"] ?? "OTP resent successfully")),
    );
    if (!res.containsKey("error")) _startTimer();
  }

  Future<void> _verifyOtp() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final res = await ApiService.verifyOtp(
      widget.mobileNumber,
      _otpController.text.trim(),
    );

    setState(() => _loading = false);

    if (res.containsKey("error")) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(res["error"])));
      return;
    }

    // ✅ Save both tokens for auto-refresh
    await ApiService.saveTokens(res["access"], res["refresh"]);
    _otpController.clear();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Verify OTP")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text("OTP sent to ${widget.mobileNumber}"),
            const SizedBox(height: 16),
            Form(
              key: _formKey,
              child: TextFormField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "Enter OTP"),
                validator: (v) => v == null || v.isEmpty ? "Enter OTP" : null,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loading ? null : _verifyOtp,
              child: _loading
                  ? const CircularProgressIndicator()
                  : const Text("Verify OTP"),
            ),
            const SizedBox(height: 16),
            Text(
              _canResend
                  ? "Didn't receive OTP? Resend now."
                  : "Resend OTP in $_start seconds",
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _canResend ? _resendOtp : null,
              child: const Text("Resend OTP"),
            ),
          ],
        ),
      ),
    );
  }
}
