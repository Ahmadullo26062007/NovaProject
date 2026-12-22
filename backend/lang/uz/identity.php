<?php

return [
    'otp' => [
        'sms' => 'Kunim: tasdiqlash kodingiz :code. Kod :minutes daqiqa amal qiladi. Uni hech kimga bermang.',
        'mail_subject' => 'Kunim tasdiqlash kodi: :code',
        'mail_body' => 'Tasdiqlash kodingiz: :code. Kod :minutes daqiqa amal qiladi. Agar bu so‘rovni siz yubormagan bo‘lsangiz, xatni e’tiborsiz qoldiring.',
        'expired' => 'Kod muddati o‘tgan. Yangi kod so‘rang.',
        'too_many_attempts' => 'Urinishlar soni tugadi. Yangi kod so‘rang.',
        'resend_wait' => 'Yangi kodni :seconds soniyadan so‘ng so‘rashingiz mumkin.',
    ],
    'password' => [
        'changed' => 'Parol o‘zgartirildi. Boshqa qurilmalardan chiqildi.',
        'reset_requested' => 'Agar bu ma’lumot bilan hisob mavjud bo‘lsa, tasdiqlash kodi yuborildi.',
        'reset_done' => 'Parol yangilandi. Barcha qurilmalardan chiqildi.',
    ],
    'identifier_taken' => 'Bu :attribute bilan hisob allaqachon mavjud.',
    'invalid_identifier' => 'Email yoki telefon raqam noto‘g‘ri.',
    'login_locked' => 'Juda ko‘p muvaffaqiyatsiz urinish. :minutes daqiqadan so‘ng qayta urinib ko‘ring.',
    'logged_out' => 'Tizimdan chiqildi.',
];
