from django.contrib.auth.models import AbstractUser
from django.db import models


class User(AbstractUser):
    """Custom user model for admin/volunteer roles"""
    ROLES = [
        ('admin', 'Admin'),
        ('volunteer', 'Volunteer'),
    ]
    role = models.CharField(max_length=20, choices=ROLES, default='volunteer')

    def __str__(self):
        return f"{self.username} ({self.role})"
