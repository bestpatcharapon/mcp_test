import os
import json
import re
from dotenv import load_dotenv
from groq import Groq

# Load environment variables
load_dotenv()

def extract_json_from_text(text):
    """
    Extracts the first valid JSON object from a string by counting braces.
    """
    text = text.strip()
    idx_open = text.find('{')
    if idx_open == -1:
        return None

    # stack counter
    count = 0
    idx_close = -1
    
    for i in range(idx_open, len(text)):
        char = text[i]
        if char == '{':
            count += 1
        elif char == '}':
            count -= 1
        
        if count == 0:
            idx_close = i
            break
            
    if idx_close != -1:
        json_candidate = text[idx_open : idx_close + 1]
        try:
            return json.loads(json_candidate)
        except json.JSONDecodeError:
            return None
    return None

def main():
    api_key = os.getenv("GROQ_API_KEY")
    if not api_key:
        print("Error: GROQ_API_KEY not found in .env files")
        return

    client = Groq(api_key=api_key)
    
    # Prompt Template for Few-Shot Learning
    prompt_template = """
Generate a JSON object for a user in a software company.
Fields: first_name, email, role (Dev, QA, DevOps).
Return ONLY the JSON.

Example:
{"first_name": "Somchai", "email": "somchai@banana.com", "role": "Dev"}

Example:
{"first_name": "Sarah", "email": "sarah@banana.com", "role": "QA"}

Current:
"""
    
    print("Generating Mock Data using Groq...")
    
    generated_data = []
    NUM_USERS = 5

    for i in range(NUM_USERS):
        try:
            print(f"Generating user {i+1}...")
            completion = client.chat.completions.create(
                messages=[
                    {
                        "role": "user",
                        "content": prompt_template,
                    }
                ],
                model="llama-3.1-8b-instant",
                temperature=0.7,
                max_tokens=200,
                top_p=1,
                stop=None,
                stream=False,
            )

            out = completion.choices[0].message.content
            
            # Use robust extractor
            user_data = extract_json_from_text(out)
            
            if user_data:
                generated_data.append(user_data)
                print(f"  Result: {user_data}")
            else:
                print(f"  Failed to extract JSON from: {out!r}")

        except Exception as e:
            print(f"  Error: {e}")

    # Output final JSON List
    print("\n--- Final JSON Dataset ---")
    print(json.dumps(generated_data, indent=2))
    
    # Save to file
    with open("mock_users.json", "w") as f:
        json.dump(generated_data, f, indent=2)
    print("\nSaved to mock_users.json")

if __name__ == "__main__":
    main()
