import os

def vulnerable_function():
    user_input = input("Enter a command: ")
    os.system(user_input)  # Command injection vulnerability (CWE-78)

if __name__ == "__main__":
    vulnerable_function()