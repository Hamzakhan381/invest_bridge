import 'package:flutter_test/flutter_test.dart';
import 'package:invest_bridge/shared/utils/validators.dart';

void main() {
  group('Validators - validateEmail', () {
    test('should return error for null email', () {
      expect(Validators.validateEmail(null), 'Email is required');
    });

    test('should return error for empty email', () {
      expect(Validators.validateEmail(''), 'Email is required');
    });

    test('should return error for email with whitespace', () {
      expect(Validators.validateEmail('test @example.com'),
          'Email cannot contain whitespace');
    });

    test('should return error for email without @', () {
      expect(Validators.validateEmail('testexample.com'), 'Email must contain @');
    });

    test('should return error for email with multiple @', () {
      expect(Validators.validateEmail('test@@example.com'),
          'Email must contain exactly one @');
    });

    test('should return error for email without period in domain', () {
      expect(Validators.validateEmail('test@examplecom'),
          'Email domain must contain a period');
    });

    test('should return null for valid email', () {
      expect(Validators.validateEmail('test@example.com'), null);
    });

    test('should return null for valid email with subdomain', () {
      expect(Validators.validateEmail('user@mail.example.com'), null);
    });
  });

  group('Validators - validatePassword', () {
    test('should return error for null password', () {
      expect(Validators.validatePassword(null), 'Password is required');
    });

    test('should return error for empty password', () {
      expect(Validators.validatePassword(''), 'Password is required');
    });

    test('should return error for password shorter than minimum length', () {
      expect(Validators.validatePassword('short'),
          'Password must be at least 8 characters');
    });

    test('should return error for password longer than maximum length', () {
      final longPassword = 'a' * 129;
      expect(Validators.validatePassword(longPassword),
          'Password must not exceed 128 characters');
    });

    test('should return null for valid password', () {
      expect(Validators.validatePassword('ValidPass123'), null);
    });

    test('should return null for password at minimum length', () {
      expect(Validators.validatePassword('12345678'), null);
    });

    test('should return null for password at maximum length', () {
      final maxPassword = 'a' * 128;
      expect(Validators.validatePassword(maxPassword), null);
    });

    test('should respect custom minLength parameter', () {
      expect(Validators.validatePassword('short', minLength: 10),
          'Password must be at least 10 characters');
    });

    test('should respect custom maxLength parameter', () {
      expect(Validators.validatePassword('12345678', maxLength: 6),
          'Password must not exceed 6 characters');
    });
  });

  group('Validators - validateConfirmPassword', () {
    test('should return error for null confirm password', () {
      expect(Validators.validateConfirmPassword(null, 'password123'),
          'Please confirm your password');
    });

    test('should return error for empty confirm password', () {
      expect(Validators.validateConfirmPassword('', 'password123'),
          'Please confirm your password');
    });

    test('should return error when passwords do not match', () {
      expect(Validators.validateConfirmPassword('password123', 'password456'),
          'Passwords do not match');
    });

    test('should return null when passwords match', () {
      expect(Validators.validateConfirmPassword('password123', 'password123'),
          null);
    });
  });

  group('Validators - validateDisplayName', () {
    test('should return error for null display name', () {
      expect(Validators.validateDisplayName(null), 'Display name is required');
    });

    test('should return error for empty display name', () {
      expect(Validators.validateDisplayName(''), 'Display name is required');
    });

    test('should return error for display name exceeding max length', () {
      final longName = 'a' * 101;
      expect(Validators.validateDisplayName(longName),
          'Display name must not exceed 100 characters');
    });

    test('should return null for valid display name', () {
      expect(Validators.validateDisplayName('John Doe'), null);
    });

    test('should return null for display name at max length', () {
      final maxName = 'a' * 100;
      expect(Validators.validateDisplayName(maxName), null);
    });

    test('should respect custom maxLength parameter', () {
      final longName = 'a' * 51;
      expect(Validators.validateDisplayName(longName, maxLength: 50),
          'Display name must not exceed 50 characters');
    });
  });

  group('Validators - validateBio', () {
    test('should return null for null bio', () {
      expect(Validators.validateBio(null), null);
    });

    test('should return null for empty bio', () {
      expect(Validators.validateBio(''), null);
    });

    test('should return error for bio exceeding max length', () {
      final longBio = 'a' * 501;
      expect(Validators.validateBio(longBio),
          'Bio must not exceed 500 characters');
    });

    test('should return null for valid bio', () {
      expect(Validators.validateBio('This is my bio'), null);
    });

    test('should return null for bio at max length', () {
      final maxBio = 'a' * 500;
      expect(Validators.validateBio(maxBio), null);
    });

    test('should respect custom maxLength parameter', () {
      final longBio = 'a' * 201;
      expect(Validators.validateBio(longBio, maxLength: 200),
          'Bio must not exceed 200 characters');
    });
  });

  group('Validators - validateUrl', () {
    test('should return null for null URL', () {
      expect(Validators.validateUrl(null), null);
    });

    test('should return null for empty URL', () {
      expect(Validators.validateUrl(''), null);
    });

    test('should return error for URL not starting with https://', () {
      expect(Validators.validateUrl('http://example.com'),
          'URL must start with https://');
    });

    test('should return error for URL without protocol', () {
      expect(Validators.validateUrl('example.com'), 'URL must start with https://');
    });

    test('should return null for valid HTTPS URL', () {
      expect(Validators.validateUrl('https://example.com'), null);
    });

    test('should return null for HTTPS URL with path', () {
      expect(Validators.validateUrl('https://example.com/path/to/resource'), null);
    });
  });

  group('Validators - validateFundingAmount', () {
    test('should return error for null amount', () {
      expect(Validators.validateFundingAmount(null), 'Funding amount is required');
    });

    test('should return error for empty amount', () {
      expect(Validators.validateFundingAmount(''), 'Funding amount is required');
    });

    test('should return error for invalid number', () {
      expect(Validators.validateFundingAmount('abc'), 'Invalid amount');
    });

    test('should return error for zero amount', () {
      expect(Validators.validateFundingAmount('0'), 'Amount must be greater than 0');
    });

    test('should return error for negative amount', () {
      expect(
          Validators.validateFundingAmount('-100'), 'Amount must be greater than 0');
    });

    test('should return error for amount exceeding maximum', () {
      expect(Validators.validateFundingAmount('1000000000'),
          'Amount exceeds maximum allowed');
    });

    test('should return null for valid amount', () {
      expect(Validators.validateFundingAmount('50000'), null);
    });

    test('should return null for decimal amount', () {
      expect(Validators.validateFundingAmount('50000.50'), null);
    });

    test('should return null for amount at maximum', () {
      expect(Validators.validateFundingAmount('999999999.99'), null);
    });

    test('should return null for minimum valid amount', () {
      expect(Validators.validateFundingAmount('0.01'), null);
    });
  });

  group('Validators - validateInvestmentRange', () {
    test('should return null when both values are null', () {
      expect(Validators.validateInvestmentRange(null, null), null);
    });

    test('should return null when minValue is null', () {
      expect(Validators.validateInvestmentRange(null, '100000'), null);
    });

    test('should return null when maxValue is null', () {
      expect(Validators.validateInvestmentRange('10000', null), null);
    });

    test('should return error when min is greater than max', () {
      expect(Validators.validateInvestmentRange('100000', '50000'),
          'Maximum must be greater than or equal to minimum');
    });

    test('should return null when min equals max', () {
      expect(Validators.validateInvestmentRange('50000', '50000'), null);
    });

    test('should return null when min is less than max', () {
      expect(Validators.validateInvestmentRange('10000', '100000'), null);
    });

    test('should return null for invalid numbers', () {
      expect(Validators.validateInvestmentRange('abc', 'def'), null);
    });
  });

  group('Validators - validateMessage', () {
    test('should return error for null message', () {
      expect(Validators.validateMessage(null), 'Message cannot be empty');
    });

    test('should return error for empty message', () {
      expect(Validators.validateMessage(''), 'Message cannot be empty');
    });

    test('should return error for whitespace-only message', () {
      expect(Validators.validateMessage('   '), 'Message cannot be empty');
    });

    test('should return error for message exceeding max length', () {
      final longMessage = 'a' * 501;
      expect(Validators.validateMessage(longMessage),
          'Message must not exceed 500 characters');
    });

    test('should return null for valid message', () {
      expect(Validators.validateMessage('Hello, this is a message'), null);
    });

    test('should return null for message at max length', () {
      final maxMessage = 'a' * 500;
      expect(Validators.validateMessage(maxMessage), null);
    });

    test('should respect custom maxLength parameter', () {
      final longMessage = 'a' * 101;
      expect(Validators.validateMessage(longMessage, maxLength: 100),
          'Message must not exceed 100 characters');
    });
  });

  group('Validators - validateText', () {
    test('should return error for required null field', () {
      expect(Validators.validateText(null, fieldName: 'Username'),
          'Username is required');
    });

    test('should return error for required empty field', () {
      expect(
          Validators.validateText('', fieldName: 'Username'), 'Username is required');
    });

    test('should return null for non-required null field', () {
      expect(Validators.validateText(null, fieldName: 'Username', required: false),
          null);
    });

    test('should return null for non-required empty field', () {
      expect(Validators.validateText('', fieldName: 'Username', required: false),
          null);
    });

    test('should return error for field exceeding max length', () {
      final longText = 'a' * 101;
      expect(
          Validators.validateText(longText, fieldName: 'Bio', maxLength: 100),
          'Bio must not exceed 100 characters');
    });

    test('should return null for valid text', () {
      expect(Validators.validateText('Valid text', fieldName: 'Description'), null);
    });

    test('should return null for text at max length', () {
      final maxText = 'a' * 100;
      expect(Validators.validateText(maxText, fieldName: 'Bio', maxLength: 100),
          null);
    });

    test('should validate required and maxLength together', () {
      final longText = 'a' * 51;
      expect(
          Validators.validateText(longText,
              fieldName: 'Title', maxLength: 50, required: true),
          'Title must not exceed 50 characters');
    });
  });
}
