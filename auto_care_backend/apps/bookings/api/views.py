from rest_framework import status, permissions
from rest_framework.response import Response
from rest_framework.views import APIView
from ..models import Booking
from .serializers import BookingSerializer
import logging

logger = logging.getLogger(__name__)

class BookingListCreateView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request, *args, **kwargs):
        """Get all bookings for logged-in user"""
        bookings = Booking.objects.filter(user=request.user).order_by("-created_at")
        serializer = BookingSerializer(bookings, many=True)
        logger.info(f"Bookings listed for user {request.user.mobile_number}: {bookings.count()} bookings")
        return Response(serializer.data)

    def post(self, request, *args, **kwargs):
        """Create new booking"""
        serializer = BookingSerializer(data=request.data, context={'request': request})
        if serializer.is_valid():
            booking = serializer.save(user=request.user)
            logger.info(f"Booking created: {booking.id} for user {request.user.mobile_number}")
            return Response(serializer.data, status=status.HTTP_201_CREATED)
        else:
            logger.warning(f"Booking creation failed for {request.user.mobile_number}: {serializer.errors}")
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)


class BookingDetailView(APIView):
    """Get, Update, or Cancel a specific booking"""
    permission_classes = [permissions.IsAuthenticated]
    
    def get_object(self, pk, user):
        try:
            return Booking.objects.get(pk=pk, user=user)
        except Booking.DoesNotExist:
            return None
    
    def get(self, request, pk):
        """Get single booking details"""
        booking = self.get_object(pk, request.user)
        if not booking:
            return Response(
                {"error": "Booking not found"},
                status=status.HTTP_404_NOT_FOUND
            )
        serializer = BookingSerializer(booking)
        return Response(serializer.data)
    
    def patch(self, request, pk):
        """Update booking (partial update)"""
        booking = self.get_object(pk, request.user)
        if not booking:
            return Response(
                {"error": "Booking not found"},
                status=status.HTTP_404_NOT_FOUND
            )
        
        if booking.status in ['completed', 'cancelled']:
            return Response(
                {"error": f"Cannot update {booking.status} booking"},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        serializer = BookingSerializer(
            booking, 
            data=request.data, 
            partial=True,
            context={'request': request}
        )
        if serializer.is_valid():
            serializer.save()
            logger.info(f"Booking {pk} updated by user {request.user.mobile_number}")
            return Response(serializer.data)
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)
    
    def delete(self, request, pk):
        """Cancel booking"""
        booking = self.get_object(pk, request.user)
        if not booking:
            return Response(
                {"error": "Booking not found"},
                status=status.HTTP_404_NOT_FOUND
            )
        
        if booking.cancel():
            logger.info(f"Booking {pk} cancelled by user {request.user.mobile_number}")
            return Response(
                {"message": "Booking cancelled successfully"},
                status=status.HTTP_200_OK
            )
        else:
            return Response(
                {"error": "Cannot cancel this booking. It may be completed or in the past."},
                status=status.HTTP_400_BAD_REQUEST
            )