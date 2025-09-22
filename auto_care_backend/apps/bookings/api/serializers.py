from rest_framework import serializers
from ..models import Booking

class BookingSerializer(serializers.ModelSerializer):
    class Meta:
        model = Booking
        fields = ["id", "vehicle_type", "date", "time_slot", "status", "created_at", "notes"]
        read_only_fields = ["id", "status", "created_at"]
