from django.db import models
from django.conf import settings
from datetime import date as date_type

class Booking(models.Model):
    VEHICLE_CHOICES = [
        ("car", "Car"),
        ("bike", "Bike"),
    ]
    STATUS_CHOICES = [
        ("pending", "Pending"),
        ("confirmed", "Confirmed"),
        ("completed", "Completed"),
        ("cancelled", "Cancelled"),
    ]

    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE)
    vehicle_type = models.CharField(max_length=10, choices=VEHICLE_CHOICES)
    date = models.DateField()
    time_slot = models.CharField(max_length=50)
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default="pending")
    created_at = models.DateTimeField(auto_now_add=True)
    notes = models.TextField(blank=True, null=True)

    class Meta:
        ordering = ['-created_at']
        indexes = [
            models.Index(fields=['user', 'date']),
            models.Index(fields=['status', 'created_at']),
        ]

    def __str__(self):
        return f"{self.user} - {self.vehicle_type} on {self.date} at {self.time_slot}"
    
    def can_cancel(self):
        """Check if booking can be cancelled"""
        return self.status in ['pending', 'confirmed'] and self.date >= date_type.today()
    
    def cancel(self):
        """Cancel the booking if allowed"""
        if self.can_cancel():
            self.status = 'cancelled'
            self.save()
            return True
        return False