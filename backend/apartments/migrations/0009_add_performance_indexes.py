from django.db import migrations, models

class Migration(migrations.Migration):
    dependencies = [
        ('apartments', '0008_bookingaudit'),
    ]

    operations = [
        migrations.AddIndex(
            model_name='facthouse',
            index=models.Index(fields=['available_units'], name='facthouse_available_idx'),
        ),
        migrations.AddIndex(
            model_name='facthouse',
            index=models.Index(fields=['price'], name='facthouse_price_idx'),
        ),
        migrations.AddIndex(
            model_name='booking',
            index=models.Index(fields=['status'], name='booking_status_idx'),
        ),
        migrations.AddIndex(
            model_name='booking',
            index=models.Index(fields=['-created_at'], name='booking_created_idx'),
        ),
        migrations.AddIndex(
            model_name='message',
            index=models.Index(fields=['-created_at'], name='message_created_idx'),
        ),
        migrations.AddIndex(
            model_name='notification',
            index=models.Index(fields=['user', 'is_read'], name='notification_user_read_idx'),
        ),
    ]