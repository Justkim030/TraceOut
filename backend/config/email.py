import logging

from django.conf import settings
from django.core.mail import send_mail
from django.db import transaction

logger = logging.getLogger(__name__)


def queue_email(subject, message, recipients):
    recipient_list = [recipient for recipient in recipients if recipient]
    if not recipient_list:
        return

    def dispatch():
        try:
            if settings.BACKGROUND_TASKS_ENABLED:
                from .tasks import deliver_email
                deliver_email.delay(subject, message, recipient_list)
            else:
                send_mail(
                    subject,
                    message,
                    settings.DEFAULT_FROM_EMAIL,
                    recipient_list,
                    fail_silently=False,
                )
        except Exception:
            logger.exception('Could not dispatch email with subject %r', subject)

    transaction.on_commit(dispatch)
