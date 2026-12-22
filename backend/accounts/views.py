from rest_framework import generics, status
from rest_framework.throttling import AnonRateThrottle
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView
from rest_framework.response import Response
from rest_framework.permissions import AllowAny
from .serializers import RegisterSerializer, UserSerializer


class AccountThrottle(AnonRateThrottle):
    scope = "mapper_accounts"
    rate = "20/min"


class LoginView(TokenObtainPairView):
    throttle_classes = [AccountThrottle]


class RefreshView(TokenRefreshView):
    throttle_classes = [AccountThrottle]


class RegisterView(generics.CreateAPIView):
    """Create a mapper without granting access to any existing building."""
    throttle_classes = [AccountThrottle]
    serializer_class = RegisterSerializer
    permission_classes = [AllowAny]

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()
        return Response(
            UserSerializer(user).data,
            status=status.HTTP_201_CREATED,
        )
