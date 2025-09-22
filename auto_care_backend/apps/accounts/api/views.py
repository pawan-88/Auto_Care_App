from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from apps.accounts.models import User, OTP
import random
from datetime import timedelta
from rest_framework.permissions import AllowAny, IsAuthenticated
from django.utils import timezone
import re
from rest_framework_simplejwt.tokens import RefreshToken
from apps.accounts.api.serializers import UserProfileSerializer
from apps.accounts.models import User, OTP

# -------------------
# Send OTP API
# -------------------
class SendOTPView(APIView):
    permission_classes = [AllowAny]
    OTP_EXPIRY_MINUTES = 5
    OTP_COOLDOWN_SECONDS = 60  # Minimum time before requesting a new OTP
    
    def post(self, request):
        print("Incoming request data:", request.data)

        mobile_number = request.data.get("mobile_number", "").strip()

        # -------------------
        # Validate mobile number
        # -------------------
        if not mobile_number:
            return Response(
                {"error": "Mobile number is required."},
                status=status.HTTP_400_BAD_REQUEST
            )

        if not mobile_number.isdigit():
            return Response(
                {"error": "Only numeric digits are allowed in mobile number."},
                status=status.HTTP_400_BAD_REQUEST
            )

        if len(mobile_number) < 10:
            return Response(
                {"error": "Mobile number is too short. Must be exactly 10 digits."},
                status=status.HTTP_400_BAD_REQUEST
            )

        if len(mobile_number) > 10:
            return Response(
                {"error": "Mobile number is too long. Must be exactly 10 digits."},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        # Rate limiting
        # -------------------
        last_otp = OTP.objects.filter(mobile_number=mobile_number).order_by('-created_at').first()
        if last_otp:
            elapsed_seconds = (timezone.now() - last_otp.created_at).total_seconds()
            if elapsed_seconds < self.OTP_COOLDOWN_SECONDS:
                wait_time = int(self.OTP_COOLDOWN_SECONDS - elapsed_seconds)
                return Response(
                    {"error": f"Please wait {wait_time} seconds before requesting a new OTP."},
                    status=status.HTTP_429_TOO_MANY_REQUESTS
                )
            
            # -------------------
        # Create or get user
        # -------------------
        user, created = User.objects.get_or_create(mobile_number=mobile_number)
        if created:
            print(f"New user created: {user.mobile_number}")

        # -------------------
        # Generate OTP
        # -------------------
        otp_code = str(random.randint(100000, 999999))
        otp_obj = OTP.objects.create(mobile_number=mobile_number, otp=otp_code)
        print(f"OTP created in DB: {otp_obj}")

        # TODO: Integrate real SMS sending here
        print(f"OTP for {mobile_number} is {otp_code}")  # temporary

        return Response({"message": "OTP sent successfully"})


# -------------------
# Verify OTP API
# -------------------
class VerifyOTPView(APIView):
    permission_classes = [AllowAny]

    def post(self, request):
        mobile_number = request.data.get("mobile_number", "").strip()
        otp_input = request.data.get("otp", "").strip()

        # -------------------
        # Validate mobile number
        # -------------------
        if not mobile_number or not re.fullmatch(r"\d{10}", mobile_number):
            return Response(
                {"error": "Invalid mobile number. Must be exactly 10 digits."},
                status=status.HTTP_400_BAD_REQUEST
            )

        # -------------------
        # Validate OTP format
        # -------------------
        if not otp_input or not otp_input.isdigit() or len(otp_input) != 6:
            return Response(
                {"error": "Invalid OTP format. Must be a 6-digit number."},
                status=status.HTTP_400_BAD_REQUEST
            )

        # -------------------
        # Fetch OTP object
        # -------------------
        otp_obj = OTP.objects.filter(mobile_number=mobile_number, otp=otp_input).last()
        if not otp_obj:
            return Response({"error": "Invalid OTP"}, status=status.HTTP_400_BAD_REQUEST)

        # -------------------
        # Check expiry (5 minutes)
        # -------------------
        if timezone.now() - otp_obj.created_at > timedelta(minutes=5):
            otp_obj.delete()  # delete expired OTP
            return Response({"error": "OTP expired"}, status=status.HTTP_400_BAD_REQUEST)

        # -------------------
        # OTP valid → create or get user
        # -------------------
        user, created = User.objects.get_or_create(mobile_number=mobile_number)

        # -------------------
        # Delete OTP after successful use
        # -------------------
        otp_obj.delete()

        # -------------------
        # Generate JWT tokens
        # -------------------
        refresh = RefreshToken.for_user(user)
        return Response({
            "refresh": str(refresh),
            "access": str(refresh.access_token),
            "is_new_user": created
        })


# -------------------
# User Profile API
# -------------------
class UserProfileView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        serializer = UserProfileSerializer(request.user)
        return Response(serializer.data)

    def put(self, request):
        serializer = UserProfileSerializer(request.user, data=request.data, partial=True)
        if serializer.is_valid():
            serializer.save()
            return Response(serializer.data)
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)
