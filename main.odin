package main

import "core:slice"
import "core:fmt"
import "core:math/rand"
import "core:strings"
import "core:unicode"

import rl "vendor:raylib"

words_data :: #load("words.txt")
get_words :: proc() -> [dynamic]string {
	words: [dynamic]string

	it := string(words_data)
	for line in strings.split_lines_iterator(&it) {
		append(&words, line)
	}

	return words
}

LetterColor :: enum {
	NotInWord,
	WrongLocation,
	Correct,
}

LetterState :: struct {
	char:  rune,
	color: LetterColor,
}

process_guess :: proc(guess: ^[5]LetterState, answer: []rune) -> bool {
	used: [5]bool

	for i in 0..<5 {
		if guess[i].char == answer[i] {
			guess[i].color = .Correct
			used[i] = true
		}
	}
    is_answer := true
    for b in used {
        if b == false {
            is_answer = false
            break
        }
    }
    if is_answer {
        return true
    }

	for i in 0..<5 {
		if guess[i].color == .Correct {
			continue
		}

		for j in 0..<5 {
			if !used[j] && guess[i].char == answer[j] {
				guess[i].color = .WrongLocation
				used[j] = true
				break
			}
		}
	}

    return false
}

validate_guess :: proc(letters: ^[5]LetterState, words: []string) -> bool {
    loop: for word in words {
        for i in 0..<5 {
            if letters[i].char != rune(word[i]) {
                continue loop
            }
        }
        return true
    }
    return false
}

draw_letters :: proc(board_state: [6][5]LetterState) {
	rows :: 6
	columns :: 5
	padding: i32 : 10
	max_size: i32 : 200

	window_width := rl.GetScreenWidth()
	window_height := rl.GetScreenHeight()

	cell_width := (window_width - (columns - 1) * padding) / columns
	cell_height := (window_height - (rows - 1) * padding) / rows

	size := min(cell_width, cell_height - 20)
	size = min(size, max_size)

	grid_width := columns * size + (columns - 1) * padding
	grid_height := rows * size + (rows - 1) * padding

	start_x := (window_width - grid_width) / 2
	start_y := (window_height - grid_height) / 2

	for row in 0..<rows {
		for column in 0..<columns {
			x := start_x + i32(column) * (size + padding)
			y := start_y + i32(row) * (size + padding)

			letter := board_state[row][column]

			color: rl.Color
			switch letter.color {
			case .NotInWord:
				color = rl.GRAY
			case .WrongLocation:
				color = rl.YELLOW
			case .Correct:
				color = rl.GREEN
			}

			rl.DrawRectangle(x, y, size, size, color)

            // draw letter
			text := fmt.ctprintf("%c", letter.char)

			text_width := rl.MeasureText(text, size)

			text_x := x + (size - text_width) / 2
			rl.DrawText(text, text_x, y, size, rl.WHITE)
		}
	}
}

draw_results :: proc(won: bool, word: string) {
	result_text := cstring("You win!" if won else "You lost...")
	word_text := fmt.ctprint("The word was:", word)

	window_width := rl.GetScreenWidth()
	window_height := rl.GetScreenHeight()

	font_size := i32(50)
	outline := i32(3)

	result_width := rl.MeasureText(result_text, font_size)
	word_width := rl.MeasureText(word_text, font_size)

	result_x := (window_width - result_width) / 2
	word_x := (window_width - word_width) / 2

	result_y := window_height / 2 - 60
	word_y := window_height / 2 + 10

	for dx in -outline..=outline {
		for dy in -outline..=outline {
			if dx != 0 || dy != 0 {
				rl.DrawText(result_text, result_x+dx, result_y+dy, font_size, rl.BLACK)
				rl.DrawText(word_text, word_x+dx, word_y+dy, font_size, rl.BLACK)
			}
		}
	}

	color := rl.BLUE
	if won {
		color = rl.GREEN
	}

	rl.DrawText(result_text, result_x, result_y, font_size, color)
	rl.DrawText(word_text, word_x, word_y, font_size, rl.WHITE)
}

main :: proc() {
	words := get_words()

	// Game state
	answer_str := rand.choice(words[:])
    fmt.print(answer_str)
    answer: [dynamic]rune
    defer delete(answer)
    for c in answer_str { // Make []rune from answer string
        append(&answer, c)
    }

	guessed := false
	guesses_used := 0
	letters_written_in_current_guess := 0
	board_state: [6][5]LetterState = {}
    backspace_held := false

	rl.SetWindowState({.WINDOW_RESIZABLE})
	rl.InitWindow(800, 600, "Wordle")

	for !rl.WindowShouldClose() {
        if guesses_used <= 6 && !guessed {
            c := rl.GetCharPressed()
            for c > 0 {
                if ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')) && letters_written_in_current_guess < 5 {
                    board_state[guesses_used][letters_written_in_current_guess].char = unicode.to_lower(c)
                    letters_written_in_current_guess += 1
                }
                c = rl.GetCharPressed()
            }

            if rl.IsKeyDown(rl.KeyboardKey.BACKSPACE) {
                if letters_written_in_current_guess > 0 && !backspace_held {
                    backspace_held = true
                    letters_written_in_current_guess -= 1
                    board_state[guesses_used][letters_written_in_current_guess].char = 0x00
                }
            } else {
                backspace_held = false
            }

            if rl.IsKeyDown(rl.KeyboardKey.ENTER) {
                if letters_written_in_current_guess == 5 && validate_guess(&board_state[guesses_used], words[:]) {
                    guessed = process_guess(&board_state[guesses_used], answer[:])
                    guesses_used += 1
                    letters_written_in_current_guess = 0
                }
            }
        }

		rl.BeginDrawing()
		draw_letters(board_state)
        if guesses_used >= 6 || guessed {
            draw_results(guessed, answer_str)
        }
		rl.EndDrawing()
	}
}
