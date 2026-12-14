//
// PHP Framework
// PHPFramework is a collection of the most common PHP functions, implemented in Swift.
//
// https://github.com/0xWDG/PHPFramework
//
// File:    PHPFrameworkPOSIX.c
// Created: 14-DEC-2026
// Creator: Wesley de Groot | @0xWDG
// Issue:   #6 (DateTime Functions)

// Expose the XSI declaration in glibc without changing Swift's imported C headers.
#define _XOPEN_SOURCE 700
#include "PHPFrameworkPOSIX.h"

char *phpframework_strptime(const char *input, const char *format, struct tm *fields) {
    return strptime(input, format, fields);
}
