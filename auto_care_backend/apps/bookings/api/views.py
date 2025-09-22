from rest_framework import status, permissions
from rest_framework.response import Response
from rest_framework.views import APIView
from ..models import Booking
from .serializers import BookingSerializer

class BookingListCreateView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request, *args, **kwargs):
        # Keep list endpoint working
        bookings = Booking.objects.filter(user=request.user).order_by("-created_at")
        serializer = BookingSerializer(bookings, many=True)
        return Response(serializer.data)

    def post(self, request, *args, **kwargs):
        serializer = BookingSerializer(data=request.data)
        if serializer.is_valid():
            serializer.save(user=request.user)
            return Response(serializer.data, status=status.HTTP_201_CREATED)
        else:
            # 🔎 Print and return full validation errors
            print("Booking validation errors:", serializer.errors)
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)
