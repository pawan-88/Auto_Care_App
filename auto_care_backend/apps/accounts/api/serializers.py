from apps.accounts.models import User
from rest_framework import serializers

class MobileSerializer(serializers.Serializer):
    mobile_number = serializers.CharField(max_length=15)

class VerifyOTPSerializer(serializers.Serializer):
    mobile_number = serializers.CharField(max_length=15)
    otp = serializers.CharField(max_length=6)

class UserProfileSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ['mobile_number', 'name', 'email', 'address', 'vehicle']
